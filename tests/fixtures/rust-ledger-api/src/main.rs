use ledger_api::api::{self, AppState};
use ledger_api::config::Config;
use ledger_api::ledger::Ledger;

#[tokio::main]
async fn main() {
    let path = std::env::args().nth(1).unwrap_or_else(|| "config/ledger.json".to_string());
    let config = match Config::load(&path) {
        Ok(config) => config,
        Err(e) => {
            eprintln!("ledgerd: {path}: {e}");
            std::process::exit(2);
        }
    };
    let listener = match tokio::net::TcpListener::bind(&config.listen).await {
        Ok(listener) => listener,
        Err(e) => {
            eprintln!("ledgerd: cannot listen on {}: {e}", config.listen);
            std::process::exit(2);
        }
    };
    let state = AppState::new(Ledger::new(config.minimum_balance_cents), config);
    println!("ledgerd listening on {}", state.config.listen);

    if let Err(e) = axum::serve(listener, api::router(state)).await {
        eprintln!("ledgerd: {e}");
        std::process::exit(1);
    }
}
