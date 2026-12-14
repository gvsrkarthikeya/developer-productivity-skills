import events

sent = []


def send_confirmation(order):
    sent.append(order["id"])


def register():
    events.subscribe(send_confirmation)
