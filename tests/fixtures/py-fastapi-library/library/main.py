from fastapi import FastAPI

from .routes import router

app = FastAPI(title="Library API")
app.include_router(router, prefix="/api")


@app.get("/healthz", include_in_schema=False)
def health():
    return {"status": "ok"}
