def init_app(app):
    @app.after_request
    def log_request(response):
        app.logger.info("audit: response status %s", response.status_code)
        return response
