use std::sync::{Arc, Mutex, MutexGuard, PoisonError};

use axum::extract::rejection::JsonRejection;
use axum::extract::{Path, State};
use axum::http::{header, HeaderMap, StatusCode};
use axum::response::{IntoResponse, Response};
use axum::routing::{get, post};
use axum::{Json, Router};
use serde::{Deserialize, Serialize};
use serde_json::json;

use crate::config::Config;
use crate::ledger::{Account, Entry, EntryKind, Ledger, LedgerError};
use crate::money::{self, MoneyError};

#[derive(Clone)]
pub struct AppState {
    pub ledger: Arc<Mutex<Ledger>>,
    pub config: Arc<Config>,
}

impl AppState {
    pub fn new(ledger: Ledger, config: Config) -> AppState {
        AppState {
            ledger: Arc::new(Mutex::new(ledger)),
            config: Arc::new(config),
        }
    }

    fn ledger(&self) -> MutexGuard<'_, Ledger> {
        self.ledger.lock().unwrap_or_else(PoisonError::into_inner)
    }

    fn authorize(&self, headers: &HeaderMap) -> Result<(), ApiError> {
        match headers.get("x-api-key").and_then(|v| v.to_str().ok()) {
            Some(key) if key == self.config.api_key => Ok(()),
            _ => Err(ApiError::Unauthorized),
        }
    }
}

pub fn router(state: AppState) -> Router {
    Router::new()
        .route("/limits", get(limits))
        .route("/accounts", post(open_account))
        .route("/accounts/{id}", get(get_account))
        .route("/accounts/{id}/deposits", post(deposit))
        .route("/accounts/{id}/withdrawals", post(withdraw))
        .with_state(state)
}

#[derive(Deserialize)]
pub struct OpenAccount {
    pub owner: String,
}

#[derive(Deserialize)]
pub struct Movement {
    pub amount: String,
}

#[derive(Serialize)]
pub struct AccountView {
    pub id: String,
    pub owner: String,
    pub balance: String,
    pub balance_cents: u32,
}

#[derive(Serialize)]
pub struct EntryView {
    pub seq: u64,
    pub kind: EntryKind,
    pub amount: String,
    pub balance_after: String,
}

#[derive(Serialize)]
pub struct MovementView {
    pub account: AccountView,
    pub entry: EntryView,
}

#[derive(Serialize)]
pub struct LimitsView {
    pub max_withdrawal: String,
    pub max_withdrawal_cents: u32,
    pub min_balance: String,
    pub min_balance_cents: u32,
}

impl From<&Account> for AccountView {
    fn from(a: &Account) -> AccountView {
        AccountView {
            id: a.id.clone(),
            owner: a.owner.clone(),
            balance: money::format_cents(a.balance_cents),
            balance_cents: a.balance_cents,
        }
    }
}

impl From<&Entry> for EntryView {
    fn from(e: &Entry) -> EntryView {
        EntryView {
            seq: e.seq,
            kind: e.kind,
            amount: money::format_cents(e.amount_cents),
            balance_after: money::format_cents(e.balance_after_cents),
        }
    }
}

pub enum ApiError {
    Unauthorized,
    MalformedBody,
    OwnerRequired,
    InvalidAmount(String),
    NotFound,
    LimitExceeded(u32),
    Ledger(LedgerError),
}

impl From<LedgerError> for ApiError {
    fn from(e: LedgerError) -> ApiError {
        match e {
            LedgerError::NoSuchAccount => ApiError::NotFound,
            other => ApiError::Ledger(other),
        }
    }
}

impl From<MoneyError> for ApiError {
    fn from(e: MoneyError) -> ApiError {
        ApiError::InvalidAmount(e.to_string())
    }
}

impl IntoResponse for ApiError {
    fn into_response(self) -> Response {
        let (status, body) = match self {
            ApiError::Unauthorized => (StatusCode::UNAUTHORIZED, json!({"error": "missing or invalid API key"})),
            ApiError::MalformedBody => (StatusCode::BAD_REQUEST, json!({"error": "malformed JSON body"})),
            ApiError::OwnerRequired => (StatusCode::BAD_REQUEST, json!({"error": "owner is required"})),
            ApiError::InvalidAmount(detail) => {
                (StatusCode::BAD_REQUEST, json!({"error": "invalid amount", "detail": detail}))
            }
            ApiError::NotFound => (StatusCode::NOT_FOUND, json!({"error": "account not found"})),
            ApiError::LimitExceeded(limit) => (
                StatusCode::UNPROCESSABLE_ENTITY,
                json!({"error": "amount exceeds the withdrawal limit", "limit": money::format_cents(limit)}),
            ),
            ApiError::Ledger(LedgerError::InsufficientFunds { balance_cents }) => (
                StatusCode::CONFLICT,
                json!({"error": "insufficient funds", "balance": money::format_cents(balance_cents)}),
            ),
            ApiError::Ledger(other) => (StatusCode::UNPROCESSABLE_ENTITY, json!({"error": other.to_string()})),
        };
        (status, Json(body)).into_response()
    }
}

fn parse_amount(text: &str) -> Result<u32, ApiError> {
    match money::parse_cents(text)? {
        0 => Err(ApiError::InvalidAmount("amount must be greater than zero".to_string())),
        cents => Ok(cents),
    }
}

async fn limits(State(state): State<AppState>) -> Json<LimitsView> {
    let c = &state.config;
    Json(LimitsView {
        max_withdrawal: money::format_cents(c.withdrawal_limit_cents),
        max_withdrawal_cents: c.withdrawal_limit_cents,
        min_balance: money::format_cents(c.minimum_balance_cents),
        min_balance_cents: c.minimum_balance_cents,
    })
}

async fn open_account(
    State(state): State<AppState>,
    headers: HeaderMap,
    body: Result<Json<OpenAccount>, JsonRejection>,
) -> Result<Response, ApiError> {
    state.authorize(&headers)?;
    let Json(req) = body.map_err(|_| ApiError::MalformedBody)?;
    let owner = req.owner.trim();
    if owner.is_empty() {
        return Err(ApiError::OwnerRequired);
    }
    let account = state.ledger().open(owner);
    let location = format!("/accounts/{}", account.id);
    Ok((StatusCode::CREATED, [(header::LOCATION, location)], Json(AccountView::from(&account))).into_response())
}

async fn get_account(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<Json<AccountView>, ApiError> {
    state.authorize(&headers)?;
    let ledger = state.ledger();
    let account = ledger.account(&id).ok_or(ApiError::NotFound)?;
    Ok(Json(AccountView::from(account)))
}

async fn deposit(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(id): Path<String>,
    body: Result<Json<Movement>, JsonRejection>,
) -> Result<Json<MovementView>, ApiError> {
    state.authorize(&headers)?;
    let Json(req) = body.map_err(|_| ApiError::MalformedBody)?;
    let amount = parse_amount(&req.amount)?;
    let mut ledger = state.ledger();
    let entry = ledger.deposit(&id, amount)?;
    let account = ledger.account(&id).ok_or(ApiError::NotFound)?;
    Ok(Json(MovementView { account: account.into(), entry: (&entry).into() }))
}

async fn withdraw(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(id): Path<String>,
    body: Result<Json<Movement>, JsonRejection>,
) -> Result<Json<MovementView>, ApiError> {
    state.authorize(&headers)?;
    let Json(req) = body.map_err(|_| ApiError::MalformedBody)?;
    let amount = parse_amount(&req.amount)?;
    if amount > state.config.withdrawal_limit_cents {
        return Err(ApiError::LimitExceeded(state.config.withdrawal_limit_cents));
    }
    let mut ledger = state.ledger();
    let entry = ledger.withdraw(&id, amount)?;
    let account = ledger.account(&id).ok_or(ApiError::NotFound)?;
    Ok(Json(MovementView { account: account.into(), entry: (&entry).into() }))
}

#[cfg(test)]
mod tests {
    use super::*;
    use axum::body::Body;
    use axum::http::Request;
    use http_body_util::BodyExt;
    use serde_json::Value;
    use tower::ServiceExt;

    const KEY: &str = "test-key";

    fn app() -> Router {
        let config = Config::from_json(
            r#"{"api_key": "test-key", "min_balance_cents": 500, "max_withdrawal_cents": 25000}"#,
        )
        .unwrap();
        router(AppState::new(Ledger::new(config.minimum_balance_cents), config))
    }

    async fn call(app: &Router, method: &str, uri: &str, key: Option<&str>, body: &str) -> (StatusCode, Value) {
        let mut req = Request::builder().method(method).uri(uri).header("content-type", "application/json");
        if let Some(key) = key {
            req = req.header("x-api-key", key);
        }
        let res = app.clone().oneshot(req.body(Body::from(body.to_string())).unwrap()).await.unwrap();
        let status = res.status();
        let bytes = res.into_body().collect().await.unwrap().to_bytes();
        (status, serde_json::from_slice(&bytes).unwrap_or(Value::Null))
    }

    #[tokio::test]
    async fn opens_an_account_and_moves_money() {
        let app = app();
        let (status, account) = call(&app, "POST", "/accounts", Some(KEY), r#"{"owner": "Ada"}"#).await;
        assert_eq!(status, StatusCode::CREATED);
        assert_eq!(account["id"], "ACC-0001");
        let (status, body) = call(&app, "POST", "/accounts/ACC-0001/deposits", Some(KEY), r#"{"amount": "120.50"}"#).await;
        assert_eq!(status, StatusCode::OK);
        assert_eq!(body["account"]["balance"], "120.50");
        let (status, body) = call(&app, "POST", "/accounts/ACC-0001/withdrawals", Some(KEY), r#"{"amount": "20"}"#).await;
        assert_eq!(status, StatusCode::OK);
        assert_eq!(body["entry"]["kind"], "withdrawal");
        assert_eq!(body["account"]["balance_cents"], 10050);
    }

    #[tokio::test]
    async fn refuses_a_withdrawal_below_the_minimum_balance() {
        let app = app();
        call(&app, "POST", "/accounts", Some(KEY), r#"{"owner": "Ada"}"#).await;
        call(&app, "POST", "/accounts/ACC-0001/deposits", Some(KEY), r#"{"amount": "100.00"}"#).await;
        let (status, body) = call(&app, "POST", "/accounts/ACC-0001/withdrawals", Some(KEY), r#"{"amount": "99.00"}"#).await;
        assert_eq!(status, StatusCode::CONFLICT);
        assert_eq!(body["balance"], "100.00");
    }

    #[tokio::test]
    async fn refuses_a_withdrawal_over_the_limit() {
        let app = app();
        call(&app, "POST", "/accounts", Some(KEY), r#"{"owner": "Ada"}"#).await;
        call(&app, "POST", "/accounts/ACC-0001/deposits", Some(KEY), r#"{"amount": "300.00"}"#).await;
        let (status, body) = call(&app, "POST", "/accounts/ACC-0001/withdrawals", Some(KEY), r#"{"amount": "250.01"}"#).await;
        assert_eq!(status, StatusCode::UNPROCESSABLE_ENTITY);
        assert_eq!(body["limit"], "250.00");
    }

    #[tokio::test]
    async fn checks_the_api_key_and_the_body() {
        let app = app();
        let (status, _) = call(&app, "POST", "/accounts", None, r#"{"owner": "Ada"}"#).await;
        assert_eq!(status, StatusCode::UNAUTHORIZED);
        let (status, _) = call(&app, "GET", "/accounts/ACC-0001", Some("wrong"), "").await;
        assert_eq!(status, StatusCode::UNAUTHORIZED);
        let (status, body) = call(&app, "POST", "/accounts", Some(KEY), r#"{"name": "Ada"}"#).await;
        assert_eq!((status, body["error"].as_str()), (StatusCode::BAD_REQUEST, Some("malformed JSON body")));
        let (status, _) = call(&app, "GET", "/accounts/ACC-0009", Some(KEY), "").await;
        assert_eq!(status, StatusCode::NOT_FOUND);
        let (status, body) = call(&app, "GET", "/limits", None, "").await;
        assert_eq!((status, body["max_withdrawal"].as_str()), (StatusCode::OK, Some("250.00")));
    }
}
