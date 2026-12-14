# shop-dashboard

A small admin dashboard for a shop. It is built with Angular NgModules
(`app.module.ts`) and shows order statistics fetched from `/api/v1/stats`.
Statistics are persisted in a PostgreSQL database.

## Running

```
npm install
npm start
```

Set `SHOP_API_KEY` in `.env` before starting the mock API.
