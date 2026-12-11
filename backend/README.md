# Meta Lift Backend

Backend foundation for the Meta Lift system, built as a FastAPI modular monolith.
This package currently provides shared infrastructure and operational health routes.

## Requirements

- Python 3.13
- [`uv`](https://docs.astral.sh/uv/)
- PostgreSQL 17 for a ready application
- Docker for building the container image

## Local setup

Run commands from this directory:

```bash
cp .env.example .env
```

Set `DATABASE_URL` to a PostgreSQL connection URL. Generate two different secrets
and put them in `JWT_SECRET_KEY` and `REFRESH_TOKEN_PEPPER`:

```bash
python -c 'import secrets; print(secrets.token_hex(32))'
```

Then install dependencies and run the app:

```bash
uv sync --locked
uv run uvicorn app.main:app --host 127.0.0.1 --port 8000
```

`GET /health/live` reports process liveness. `GET /health/ready` checks PostgreSQL
with `SELECT 1`. Both return the shared response envelope and propagate `X-Trace-Id`.
The OpenAPI page is available at `/docs`.

## Docker

Build and run the application with a configured environment file:

```bash
docker build -t metalift-backend .
docker run --rm --env-file .env -p 8000:8000 metalift-backend
```

The container expects PostgreSQL to be reachable at the host and port in
`DATABASE_URL`. It does not create or migrate database objects.

## Quality checks

```bash
uv sync --locked
uv run ruff check .
uv run ruff format --check .
uv run mypy app
uv run pytest
```

## Core interfaces

- `app.core.responses.success_response()` builds the shared JSON envelope.
- `app.core.responses.error_response()` returns a sanitized error envelope.
- `app.core.database.get_db()` provides one SQLAlchemy Session per request.
- `app.core.security.access_token` creates and validates HS256 access tokens.
- `app.core.security.password` hashes and verifies Argon2id passwords.
- `app.core.security.refresh_token` creates opaque refresh tokens and HMAC digests.

All secrets and connection details come from environment configuration. The
current package contains no business endpoints, role modules, external service
clients, schema migrations, or database initialization scripts.
