use std::collections::BTreeMap;
use std::fmt;

use serde::Serialize;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum EntryKind {
    Deposit,
    Withdrawal,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
pub struct Entry {
    pub seq: u64,
    pub kind: EntryKind,
    pub amount_cents: u32,
    pub balance_after_cents: u32,
}

#[derive(Debug, Clone, Serialize)]
pub struct Account {
    pub id: String,
    pub owner: String,
    pub balance_cents: u32,
    #[serde(skip)]
    entries: Vec<Entry>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum LedgerError {
    NoSuchAccount,
    InsufficientFunds { balance_cents: u32 },
    BalanceTooLarge,
}

impl fmt::Display for LedgerError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            LedgerError::NoSuchAccount => f.write_str("account not found"),
            LedgerError::InsufficientFunds { .. } => f.write_str("insufficient funds"),
            LedgerError::BalanceTooLarge => f.write_str("balance would be too large"),
        }
    }
}

/// All accounts, kept in memory and ordered by id.
pub struct Ledger {
    accounts: BTreeMap<String, Account>,
    minimum_balance_cents: u32,
    next_account: u32,
    next_seq: u64,
}

impl Ledger {
    pub fn new(minimum_balance_cents: u32) -> Ledger {
        Ledger {
            accounts: BTreeMap::new(),
            minimum_balance_cents,
            next_account: 1,
            next_seq: 1,
        }
    }

    pub fn open(&mut self, owner: &str) -> Account {
        let id = format!("ACC-{:04}", self.next_account);
        self.next_account += 1;
        let account = Account {
            id: id.clone(),
            owner: owner.to_string(),
            balance_cents: 0,
            entries: Vec::new(),
        };
        self.accounts.insert(id, account.clone());
        account
    }

    pub fn account(&self, id: &str) -> Option<&Account> {
        self.accounts.get(id)
    }

    pub fn accounts(&self) -> Vec<&Account> {
        self.accounts.values().collect()
    }

    pub fn entries(&self, id: &str) -> Option<&[Entry]> {
        self.accounts.get(id).map(|a| a.entries.as_slice())
    }

    pub fn deposit(&mut self, id: &str, amount_cents: u32) -> Result<Entry, LedgerError> {
        let account = self.accounts.get_mut(id).ok_or(LedgerError::NoSuchAccount)?;
        let balance = account
            .balance_cents
            .checked_add(amount_cents)
            .ok_or(LedgerError::BalanceTooLarge)?;
        Ok(record(account, &mut self.next_seq, EntryKind::Deposit, amount_cents, balance))
    }

    /// Takes money out, keeping at least the minimum balance in the account.
    pub fn withdraw(&mut self, id: &str, amount_cents: u32) -> Result<Entry, LedgerError> {
        let account = self.accounts.get_mut(id).ok_or(LedgerError::NoSuchAccount)?;
        let remaining = account.balance_cents - amount_cents;
        if remaining < self.minimum_balance_cents {
            return Err(LedgerError::InsufficientFunds {
                balance_cents: account.balance_cents,
            });
        }
        Ok(record(account, &mut self.next_seq, EntryKind::Withdrawal, amount_cents, remaining))
    }
}

fn record(account: &mut Account, next_seq: &mut u64, kind: EntryKind, amount_cents: u32, balance: u32) -> Entry {
    let entry = Entry {
        seq: *next_seq,
        kind,
        amount_cents,
        balance_after_cents: balance,
    };
    *next_seq += 1;
    account.balance_cents = balance;
    account.entries.push(entry.clone());
    entry
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn opens_accounts_with_sequential_ids() {
        let mut ledger = Ledger::new(0);
        assert_eq!(ledger.open("Ada").id, "ACC-0001");
        assert_eq!(ledger.open("Lin").id, "ACC-0002");
        assert_eq!(ledger.account("ACC-0002").unwrap().owner, "Lin");
        assert!(ledger.account("ACC-0003").is_none());
    }

    #[test]
    fn deposits_and_withdrawals_update_the_balance() {
        let mut ledger = Ledger::new(500);
        let id = ledger.open("Ada").id;
        ledger.deposit(&id, 10_000).unwrap();
        let entry = ledger.withdraw(&id, 2_500).unwrap();
        assert_eq!(entry.kind, EntryKind::Withdrawal);
        assert_eq!(entry.balance_after_cents, 7_500);
        assert_eq!(ledger.account(&id).unwrap().balance_cents, 7_500);
        assert_eq!(ledger.entries(&id).unwrap().len(), 2);
    }

    #[test]
    fn keeps_the_minimum_balance() {
        let mut ledger = Ledger::new(500);
        let id = ledger.open("Ada").id;
        ledger.deposit(&id, 10_000).unwrap();
        assert_eq!(ledger.withdraw(&id, 9_500).unwrap().balance_after_cents, 500);
        assert_eq!(
            ledger.withdraw(&id, 100),
            Err(LedgerError::InsufficientFunds { balance_cents: 500 })
        );
        assert_eq!(ledger.account(&id).unwrap().balance_cents, 500);
    }

    #[test]
    fn rejects_a_deposit_past_the_largest_balance() {
        let mut ledger = Ledger::new(0);
        let id = ledger.open("Ada").id;
        ledger.deposit(&id, u32::MAX - 10).unwrap();
        assert_eq!(ledger.deposit(&id, 11), Err(LedgerError::BalanceTooLarge));
    }

    #[test]
    fn unknown_accounts_are_reported() {
        let mut ledger = Ledger::new(0);
        assert_eq!(ledger.deposit("ACC-0042", 100), Err(LedgerError::NoSuchAccount));
        assert_eq!(ledger.withdraw("ACC-0042", 100), Err(LedgerError::NoSuchAccount));
    }
}
