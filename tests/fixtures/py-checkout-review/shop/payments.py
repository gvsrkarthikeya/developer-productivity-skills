LEDGER = []


def charge(amount):
    LEDGER.append(amount)
    return {"charged": str(amount)}
