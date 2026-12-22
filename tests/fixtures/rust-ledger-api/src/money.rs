use std::fmt;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum MoneyError {
    Empty,
    Invalid,
    TooManyDecimals,
    TooLarge,
}

impl fmt::Display for MoneyError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        let text = match self {
            MoneyError::Empty => "amount is empty",
            MoneyError::Invalid => "amount must look like 12.34",
            MoneyError::TooManyDecimals => "amount has more than two decimals",
            MoneyError::TooLarge => "amount is too large",
        };
        f.write_str(text)
    }
}

/// Parses an amount such as "12.34", "12.5" or "12" into cents.
pub fn parse_cents(text: &str) -> Result<u32, MoneyError> {
    if text.is_empty() {
        return Err(MoneyError::Empty);
    }
    let (whole, fraction) = match text.split_once('.') {
        Some((whole, fraction)) => (whole, Some(fraction)),
        None => (text, None),
    };
    if whole.is_empty() || !whole.bytes().all(|b| b.is_ascii_digit()) {
        return Err(MoneyError::Invalid);
    }
    let cents_part = match fraction {
        None => 0,
        Some(f) if f.is_empty() || !f.bytes().all(|b| b.is_ascii_digit()) => {
            return Err(MoneyError::Invalid)
        }
        Some(f) if f.len() > 2 => return Err(MoneyError::TooManyDecimals),
        Some(f) if f.len() == 1 => u32::from(f.as_bytes()[0] - b'0') * 10,
        Some(f) => u32::from(f.as_bytes()[0] - b'0') * 10 + u32::from(f.as_bytes()[1] - b'0'),
    };
    let mut units: u32 = 0;
    for digit in whole.bytes() {
        units = units
            .checked_mul(10)
            .and_then(|u| u.checked_add(u32::from(digit - b'0')))
            .ok_or(MoneyError::TooLarge)?;
    }
    units
        .checked_mul(100)
        .and_then(|c| c.checked_add(cents_part))
        .ok_or(MoneyError::TooLarge)
}

/// Formats cents as "12.34".
pub fn format_cents(cents: u32) -> String {
    format!("{}.{:02}", cents / 100, cents % 100)
}
