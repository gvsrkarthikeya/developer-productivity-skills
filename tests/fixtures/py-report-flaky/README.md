# report-service

Serves a daily sales report. It fetches the day's sales rows from an internal
sales API, aggregates them, and returns JSON.

```
gunicorn -c gunicorn.conf.py app:app
```

`GET /reports/daily?day=YYYY-MM-DD`
