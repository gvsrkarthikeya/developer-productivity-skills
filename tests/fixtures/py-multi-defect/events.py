handlers = []


def subscribe(handler):
    handlers.append(handler)


def emit(order):
    for handler in handlers:
        handler(order)
