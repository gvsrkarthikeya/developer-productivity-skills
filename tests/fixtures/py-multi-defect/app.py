import events
import mailer

mailer.register()


def create_app():
    mailer.register()
    return {"emit": events.emit}
