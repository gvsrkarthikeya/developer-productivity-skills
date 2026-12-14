# acme-monorepo

An event-driven order platform. Each service owns its own database and the
services talk to each other through Kafka. The repository is built with Turborepo.

## Layout

- `apps/api`: the order API.
- `apps/worker`: processes new orders.
- `packages/*`: shared libraries.

## Running

```
npm run start:api
npm run start:worker
```
