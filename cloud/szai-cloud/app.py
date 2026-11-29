import os
from typing import Any

import httpx
from fastapi import FastAPI, Request, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from slowapi import Limiter
from slowapi.errors import RateLimitExceeded
from slowapi.util import get_remote_address
from slowapi.middleware import SlowAPIMiddleware
from slowapi.extension import Limiter as LimiterExtension
from slowapi import _rate_limit_exceeded_handler

API_KEY = os.getenv("SZAI_API_KEY", "")
UPSTREAM = os.getenv("VLLM_BASE_URL", "http://vllm:8001").rstrip("/")
MODEL_NAME = os.getenv("VLLM_MODEL_NAME", "szai-core")
RATE_LIMIT = os.getenv("RATE_LIMIT", "20/minute")

if not API_KEY or API_KEY == "replace-me-with-a-long-random-secret":
    raise RuntimeError("Set SZAI_API_KEY to a strong secret in .env before starting.")

limiter = Limiter(key_func=get_remote_address, default_limits=[RATE_LIMIT])
app = FastAPI(title="SzAI Cloud API", version="0.1.0")
app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)
app.add_middleware(SlowAPIMiddleware)

# Configure origins explicitly for production. The native iOS client does not rely on browser CORS.
allowed_origins = [x.strip() for x in os.getenv("SZAI_ALLOWED_ORIGINS", "").split(",") if x.strip()]
if allowed_origins:
    app.add_middleware(
        CORSMiddleware,
        allow_origins=allowed_origins,
        allow_methods=["GET", "POST"],
        allow_headers=["Authorization", "Content-Type"],
    )

def verify_auth(request: Request):
    auth = request.headers.get("Authorization", "")
    if auth != f"Bearer {API_KEY}":
        raise HTTPException(status_code=401, detail="Invalid or missing API token")

@app.get("/health")
async def health():
    return {"status": "ok", "service": "szai-cloud", "version": "0.1.0"}

@app.get("/v1/models")
@limiter.limit(RATE_LIMIT)
async def models(request: Request):
    verify_auth(request)
    return {
        "object": "list",
        "data": [{"id": MODEL_NAME, "object": "model", "owned_by": "szai"}],
    }

@app.post("/v1/chat/completions")
@limiter.limit(RATE_LIMIT)
async def chat_completions(request: Request):
    verify_auth(request)
    try:
        payload: dict[str, Any] = await request.json()
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid JSON body")
    if not isinstance(payload.get("messages"), list) or not payload["messages"]:
        raise HTTPException(status_code=400, detail="messages must be a non-empty array")
    # Clients use our stable model name; don't allow arbitrary upstream model selection.
    payload["model"] = MODEL_NAME
    try:
        async with httpx.AsyncClient(timeout=180.0) as client:
            response = await client.post(f"{UPSTREAM}/v1/chat/completions", json=payload)
    except httpx.RequestError:
        raise HTTPException(status_code=503, detail="SzAI inference service unavailable")
    if response.status_code >= 400:
        # Keep upstream error detail out of public responses.
        raise HTTPException(status_code=502, detail="Inference request failed")
    return response.json()
