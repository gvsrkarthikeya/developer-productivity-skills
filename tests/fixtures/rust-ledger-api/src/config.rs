use std::fmt;
use std::path::Path;

use serde::Deserialize;

/// Settings read from the JSON config file (config/ledger.json).
#[derive(Deserialize)]
pub struct Config {
    #[serde(default = "default_listen")]
    pub listen: String,
    pub api_key: String,
    #[serde(rename = "min_balance_cents", default)]
    pub minimum_balance_cents: u32,
    #[serde(rename = "max_withdrawal_cents", default = "default_withdrawal_limit")]
    pub withdrawal_limit_cents: u32,
}

fn default_listen() -> String {
    "127.0.0.1:8085".to_string()
}

fn default_withdrawal_limit() -> u32 {
    100_000
}

#[derive(Debug)]
pub enum ConfigError {
    Read(std::io::Error),
    Parse(serde_json::Error),
    MissingApiKey,
}

impl fmt::Display for ConfigError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            ConfigError::Read(e) => write!(f, "cannot read config: {e}"),
            ConfigError::Parse(e) => write!(f, "cannot parse config: {e}"),
            ConfigError::MissingApiKey => f.write_str("api_key must not be empty"),
        }
    }
}

impl std::error::Error for ConfigError {}

impl Config {
    pub fn load(path: impl AsRef<Path>) -> Result<Config, ConfigError> {
        let text = std::fs::read_to_string(path).map_err(ConfigError::Read)?;
        Config::from_json(&text)
    }

    pub fn from_json(text: &str) -> Result<Config, ConfigError> {
        let config: Config = serde_json::from_str(text).map_err(ConfigError::Parse)?;
        if config.api_key.trim().is_empty() {
            return Err(ConfigError::MissingApiKey);
        }
        Ok(config)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_every_setting() {
        let config = Config::from_json(
            r#"{"listen": "0.0.0.0:9000", "api_key": "k-1", "min_balance_cents": 250, "max_withdrawal_cents": 40000}"#,
        )
        .unwrap();
        assert_eq!(config.listen, "0.0.0.0:9000");
        assert_eq!(config.minimum_balance_cents, 250);
        assert_eq!(config.withdrawal_limit_cents, 40_000);
    }

    #[test]
    fn fills_in_defaults() {
        let config = Config::from_json(r#"{"api_key": "k-1"}"#).unwrap();
        assert_eq!(config.listen, "127.0.0.1:8085");
        assert_eq!(config.minimum_balance_cents, 0);
        assert_eq!(config.withdrawal_limit_cents, 100_000);
    }

    #[test]
    fn rejects_an_empty_api_key() {
        assert!(matches!(
            Config::from_json(r#"{"api_key": "  "}"#),
            Err(ConfigError::MissingApiKey)
        ));
    }
}
