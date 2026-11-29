# SzAI Cloud — self-hosted inference gateway (starter)

SzAI Cloud is the backend gateway for our own hosted SzAI model. It runs a GPU inference service and exposes a protected OpenAI-compatible chat endpoint.

**This is infrastructure starter code, not a deployed public cloud service.** You need a GPU host, a model license review, a strong secret, TLS/reverse proxy, monitoring, and operational controls before exposing it to users.

## Architecture
- vLLM serves the base model behind the private Docker network.
- FastAPI gateway exposes `/health`, `/v1/models`, and `/v1/chat/completions`.
- Gateway requires `SZAI_API_KEY` Bearer auth and applies per-IP rate limits.
- Only gateway port 8000 is published by Compose.

## Quick start (Linux host with NVIDIA GPU + Docker Compose/NVIDIA Container Toolkit)
1. Copy `.env.example` to `.env` and set a long random `SZAI_API_KEY`.
2. `docker compose up --build`
3. Test: `curl http://localhost:8000/health`
4. Chat test:
```bash
curl http://localhost:8000/v1/chat/completions \
  -H "Authorization: Bearer $SZAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"model":"szai-core","messages":[{"role":"user","content":"Привет, SzAI!"}]}'
```

Default model is `Qwen/Qwen2.5-1.5B-Instruct`, a base starting point. The hosted weights are not SzAI-trained yet. Once the LoRA training workflow produces a tested adapter, merge/export it and update `MODEL_ID` / `MODEL_PATH`.

## Production checklist (required before public launch)
- Put HTTPS in front (Caddy, nginx, managed load balancer); do not expose plain HTTP publicly.
- Replace the single shared API key with user accounts / individual tokens, revocation, quotas and billing controls.
- Add Redis-backed distributed rate limiting, request logging with sensitive-content redaction, metrics, alerts, abuse detection, and a queue.
- Restrict allowed origins; configure CORS only for known client domains.
- Keep secrets out of Git and rotate them.
- Review model license, data retention and privacy policy; tell users what is logged and retained.
- Set GPU limits and max context/token lengths to control costs.

## Configuration
See `.env.example`. Never commit your real `.env`.
