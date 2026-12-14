CODES = {"SAVE10": 10.0}


def apply_code(total, code):
    return total - CODES.get(code, 0.0)


def format_money(value):
    return f"{value:.2f}"
