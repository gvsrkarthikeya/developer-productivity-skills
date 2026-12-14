import app
import mailer
from pricing import apply_code


def test_apply_code_reduces_total():
    assert apply_code(50.0, "SAVE10") == 40.0


def test_confirmation_is_sent():
    app.create_app()["emit"]({"id": "o1"})
    assert "o1" in mailer.sent
