# Services-Freelancing-Platform

## Local configuration

Create a local `.env` from `.env.example`, replace the placeholder secret and
database credentials, and keep `.env` out of version control. The default
settings support local HTTP development and SQL Server in Docker.

Run locally with `python app.py`. Debug mode is off by default; set
`FLASK_DEBUG=true` only for local development. `SESSION_COOKIE_SECURE` defaults
to `false` so cookies work over localhost HTTP. Set it to `true` for HTTPS
deployments. Sessions expire after 30 minutes of inactivity by default; set
`SESSION_LIFETIME_MINUTES` to change this interval. Cookies retain `HttpOnly`
and `SameSite=Lax` protections.

## Production deployment

Install dependencies from `requirements.txt`, then run the Flask WSGI app with
Waitress, for example:

```powershell
waitress-serve --listen=127.0.0.1:8000 app:app
```

For a public deployment, put Waitress behind a TLS-terminating reverse proxy,
set `SESSION_COOKIE_SECURE=true`, keep `FLASK_DEBUG=false`, and set
`DB_TRUST_SERVER_CERTIFICATE=false` when SQL Server presents a trusted
certificate. Use `DB_ENCRYPT=yes` for encrypted SQL connections. If the app is
behind a known reverse proxy, set `TRUSTED_PROXY_COUNT` to the number of trusted
proxy hops so rate limits use the client address. It defaults to `0` and does
not trust forwarded headers.

Flask-Limiter uses in-memory storage by default for local development. Each
process or server has its own counters, and counters reset on restart, so this
does not provide consistent limits across multiple workers or machines. Set
`RATELIMIT_STORAGE_URI` to a shared Redis-compatible backend in production.

Login POSTs are limited to 5 attempts per minute per client IP. Registration
POSTs are limited to 3 attempts per hour per client IP. Rate limited requests
receive a 429 response with a short retry message. The security headers include
a Content Security Policy that allows the templates' existing inline styles,
scripts, and event handlers while restricting other resource loading.

## Tests

Install dependencies with `python -m pip install -r requirements.txt` and run
the mocked unit and route suite with `python -m pytest`. A coverage report for
the exercised application modules can be generated with:

```powershell
python -m pytest --cov=app --cov=auth --cov=project_management --cov=project_editing --cov=proposal_management --cov=client_proposals --cov=assignment_management --cov=payment_management --cov=review_management --cov=admin_reports --cov=db --cov-report=term-missing
```
The SQL Server metadata checks are marked `sqlserver` and remain skipped unless
all three settings below are explicitly supplied:

- `TEST_SQLSERVER_CONNECTION_STRING` with an explicit `Database` or
  `Initial Catalog` value.
- `TEST_SQLSERVER_DATABASE` matching that connection string and naming a
  separate disposable database (never `FreelanceDB`).
- `TEST_SQLSERVER_DISPOSABLE=yes` as an explicit opt-in.

The integration checks verify only schema and advanced-object metadata; they
do not write rows or execute application procedures.
