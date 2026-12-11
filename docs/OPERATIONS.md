# Operations contract (Aether)

How to run an Aether HTTP API behind a load balancer. Companion to [`SCOPE.md`](SCOPE.md). Demo application: [`aether-demo`](https://github.com/mburakmmm/aether-demo).

## Bind and process shape

| Knob | Role |
|------|------|
| `AETHER_HOST` | Empty / `0.0.0.0` = all interfaces. IPv4/IPv6 **literal** → `nox.http.configure(bind_address=...)`. Hostname fails boot. |
| `AETHER_PORT` | Listen port. Default drain tree is `<tmpdir>/aether-life-<port>/`. |
| `AETHER_LIFECYCLE_DIR` | Optional parent: drain files live at `<dir>/<port>/`. Missing parents are created. When unset, `<tmpdir>/aether-life-<port>/` (`tmpdir` = `TMPDIR` / `TEMP` / `TMP` / platform temp). Poll and drain-wait use a monotonic clock. |
| `AETHER_WORKERS` | OS accept workers for `serve_multicore*`. Default **1**. Nox ≥ 2.9 grows the pool to this value (max 64). |
| `NOX_POOL_WORKERS` | Optional. `./run.sh` still exports it for child processes. The live pool no longer requires it to be set before exec. |
| `AETHER_IPV6` / `AETHER_IPV6_ONLY` | Dual-stack / v6-only; see `NOX_LIMITATIONS.md`. |

**Product default for maturity:** `AETHER_WORKERS=1` plus an external load balancer when you need horizontal scale. Multicore is opt-in when all mutable state is external (DB, Redis, etc.). In-memory `RateStore` and `Metrics` stay **worker-local**.

## Health and drain order

1. LB marks the instance in service while `GET /health` returns **200**. Use `GET /ready` when the instance must also pass application checks (`Application.on_ready`). No hook means ready after boot. A hook that returns false or raises is **503** and the error text is not returned. `AETHER_READY_TIMEOUT_MS` (default 1000) marks the instance not ready when the hooks return after that deadline. A hook that never returns still occupies the worker; Nox does not cancel it. While draining, liveness is also **503**, so a kubelet liveness probe needs a failure threshold that survives the drain window.
2. Start drain: `POST /__aether/shutdown` (only if `AETHER_SHUTDOWN_ROUTE=1`) or write the stopping file / call `request_shutdown` from the supervisor. `begin_shutdown` also sets a process-local `nox.atomic.Event` when `AETHER_WORKERS>1`. Workers that received that handle in `handler_config` see it on the next request. An operator touch of the file is still observed within `AETHER_STOP_POLL_MS`.
3. While draining, `GET /health` and application traffic return **503** (LB removes the instance). Accept may still be open during the 503 window.
4. `request_shutdown` / SIGTERM stop accept; in-flight work has `AETHER_DRAIN_TIMEOUT_MS` (default 10000).
5. Process exits; supervisor runs process-once cleanup (migrate is **not** inside `build()`).

### System-route policy

| Route | Built-in rate limit | Global guards | Global pipes / interceptors |
|-------|---------------------|---------------|-----------------------------|
| `GET /health` | no | no | no |
| `GET /ready` | no | no | no |
| `GET /metrics` | no | **yes** | **yes** |
| `POST /__aether/shutdown` | no | **yes** | **yes** |

`/health` is an LB probe: it must not become 401/422/429 from app-wide hooks. It still returns **503** while draining.

`/metrics` is mounted only when `AETHER_METRICS=1` (default on in dev/test). It skips the built-in limiter so scrapes do not spend quota, but **global guards still apply**. Production defaults: set `AETHER_METRICS=0` unless the scrape network is trusted, or put a process-wide bearer/API-key guard in front. Prefer an internal scrape path over a public `/metrics`.

Enable `AETHER_SHUTDOWN_ROUTE` only on a trusted network; a process-wide guard (if installed) still applies to shutdown. OpenAPI `/docs` and `/openapi.json` stay normal application traffic.

### TLS

- Both `AETHER_TLS_CERT` and `AETHER_TLS_KEY` empty → plain HTTP.
- Both set → TLS (`require_tls_files` checks the paths exist at serve time).
- Exactly one set → **boot failure** (no silent HTTP fallback).

## Proxy and client identity

- `AETHER_TRUST_X_FORWARDED_FOR=1` requires `AETHER_TRUSTED_PROXIES` (address or CIDR) and `AETHER_REQUEST_HEADERS=1`.
- Client for rate-limit / identity = rightmost XFF hop that is not itself trusted. Canonical IP forms share one key.
- Bare handle (`AETHER_REQUEST_HEADERS=0`) still passes the socket peer; it cannot prove XFF.

## Structured request log (minimum fields)

When emitting access logs (built-in `AETHER_LOG_REQUESTS` and/or an app interceptor via `aether.logx`):

| Field | Meaning |
|-------|---------|
| `request_id` | UUID v7 when `AETHER_REQUEST_ID=1` |
| `traceparent` | W3C trace header when `AETHER_TRACE=1` (default). A valid lowercase header keeps its trace id. The parent id is 8 fresh random bytes. Uppercase hex starts a new trace. |
| `method` | HTTP method |
| `path` | Normalized path (no query) |
| `status` | Response status |
| `elapsed` / `elapsed_ms` | Monotonic duration |

`aether.logx` redacts secret field names (`password`, `token`, `authorization`, …) and masks `key=value` assignments. Keep that behavior; do not log raw bearer tokens.

Built-in line form (`AETHER_LOG_REQUESTS=1`):

```text
METHOD /path -> STATUS ELAPSEDms id=REQUEST_ID trace=TRACEPARENT
```

JSON form (demo interceptor): `aether.logx.info("http_request", {method, path, status, elapsed_ms})` — `request_id` is injected by `request_fields`.

## Metrics

`GET /metrics` is **`scope: "worker"`**, not a process aggregate. With `workers>1`, either scrape each worker behind a sticky path, turn metrics off (`AETHER_METRICS=0`), or export from an external backend. Optional OTel/exporter packages stay **out of core**.

## Rate limit

In-memory limiter is worker-local. Prefer gateway/proxy quotas for cluster-wide caps. See `SCOPE.md`.

## Pin matrix (runtime)

| Aether | Nox floor |
|--------|-----------|
| 0.17.0–0.17.4 | ≥ 2.2.113 |
| 0.18.x | ≥ 2.9.0 |
| 1.0.x (target) | ≥ 2.9.0 (or the floor frozen at tag day) |

## Checklist before production traffic

- [ ] `AETHER_WORKERS` and `NOX_POOL_WORKERS` agreed with the ops model
- [ ] `/health` wired in the LB; drain order rehearsed
- [ ] Secrets only in env (`DEMO_JWT_SECRET`, DB URL); never in images
- [ ] OpenAPI off or internal-only in production if unused (`AETHER_OPENAPI=0`)
- [ ] Request logs on with redaction; no PII in custom fields without review
