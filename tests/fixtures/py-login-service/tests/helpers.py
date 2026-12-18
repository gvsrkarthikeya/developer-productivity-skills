from auth import passwords


class FakeStore:
    def __init__(self):
        self.users = {}
        self.saves = 0

    def add(self, email, password, disabled=False, failed_attempts=0):
        salt = "s4lt"
        self.users[email] = {
            "id": len(self.users) + 1,
            "email": email,
            "salt": salt,
            "password_hash": passwords.hash_password(password, salt),
            "disabled": disabled,
            "failed_attempts": failed_attempts,
        }
        return self.users[email]

    def find_by_email(self, email):
        return self.users.get(email)

    def save(self, user):
        self.users[user["email"]] = user
        self.saves += 1
