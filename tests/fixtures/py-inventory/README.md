# inventory-api

An inventory REST API built with Django REST framework. Stock levels are stored
in PostgreSQL through SQLAlchemy, and all endpoints live under `/v2/items`.

## Running

```
python manage.py runserver
```

Copy `.env` and set `INVENTORY_API_KEY` before starting.
