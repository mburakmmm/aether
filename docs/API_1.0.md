# Aether 1.0 public API surface (freeze candidate)

Anything listed here is covered by the semver policy in [`SEMVER.md`](SEMVER.md). Unlisted modules under the package root may change without a major bump until promoted here.

## Modules (import paths)

| Import | Role |
|--------|------|
| `aether.application` | `Application`, `boot_for_serve`, `boot_with_config`, `dispatch_from_parts`, `finalize_serve`, `arm_drain`, `EMPTY_HEADERS` |
| `aether.entry` | `boot_factory` for a bare `make_handle` in the application package |
| `aether.server` | Listen/serve helpers, `print_listen`, `effective_workers`, `apply_pool_workers`, TLS helpers |
| `aether.config` | `Config`, `load`, `defaults`, env knobs |
| `aether.module` | `ModuleBuilder`, `RouteOptions`, route registration |
| `aether.context` | `HttpContext`, TaskLocal begin/finish, request values |
| `aether.trace` | W3C `traceparent`. Lowercase hex only. Trace id is 16 random bytes; parent id is 8 |
| `aether.response` | `json_ok` / `json_created` / `json_no_content`, headers, cookies |
| `aether.errors` | `HttpError` hierarchy |
| `aether.dto` | `DtoSchema`, validation helpers |
| `aether.guard` | `bearer`, `api_key`, `jwt_bearer`, … |
| `aether.pipe` | Validation pipes |
| `aether.interceptor` | `InterceptorFns`, `make_interceptor` |
| `aether.jwt` | `encode` / `decode` (HS256 + Aether time policy) |
| `aether.openapi` / `aether.swagger` | OpenAPI doc + Swagger UI routes |
| `aether.logx` | Redacting structured log helpers |
| `aether.lifecycle` | Drain flag, `is_stopping`, `begin_shutdown`, `request_shutdown` |
| `aether.testing` | In-process HTTP helpers for tests |
| `aether.container` | Provider **name** registry (`provide`) |
| `aether.cors` | CORS preflight / origin helpers |
| `aether.rate_limit` | `RateStore`, `rate_limit_interceptor`, `rate_limit_interceptor_capped` |
| `aether.metrics` | In-process worker-scoped counters |
| `aether.gateway` | WebSocket gateway + rooms |
| `aether.queue` | SQLite job queue + reclaim / DLQ |

Optional engine modules (`aether.engine_yyjson`, `aether.engine_brotli`, `aether.engine_zstd`, `aether.engine_lz4`) and `aether.base64` stay **stable when imported**, but are not required for a minimal HTTP API.

## Config env (stable names)

`AETHER_PORT`, `AETHER_HOST`, `AETHER_WORKERS`, `AETHER_IPV6`, `AETHER_IPV6_ONLY`, `AETHER_OPENAPI`, `AETHER_OPENAPI_BEARER`, `AETHER_LOG_REQUESTS`, `AETHER_REQUEST_ID`, `AETHER_TRACE`, `AETHER_READY_TIMEOUT_MS`, `AETHER_LOG_LEVEL`, `AETHER_METRICS`, `AETHER_METRICS_ROUTES`, `AETHER_RATE_LIMIT*`, `AETHER_TRUST_X_FORWARDED_FOR`, `AETHER_TRUSTED_PROXIES`, `AETHER_REQUEST_HEADERS`, `AETHER_SHUTDOWN_ROUTE`, `AETHER_DRAIN_TIMEOUT_MS`, `AETHER_STOP_POLL_MS`, `AETHER_HTTP2`, `AETHER_HTTP3`, `AETHER_JSON`, TLS paths, body/header limits.

`AETHER_OPENAPI_BEARER=1` documents `bearerAuth` on operations that do not set their own scheme. `ModuleBuilder.security` / `RouteOptions.security` is `bearer`, `apiKey`, or `none`. A guard does not choose the scheme. The DTO name `Error` is reserved.

Process env consumed by Nox (not Aether-owned, but documented): `NOX_POOL_WORKERS`.

## System routes (stable behavior)

| Route | Early rate limit | Global guards | Global pipes / interceptors | Notes |
|-------|------------------|---------------|-----------------------------|-------|
| `GET /health` | skipped | skipped | skipped | Liveness body `{"status":"ok"}`; still **503** while draining |
| `GET /ready` | skipped | skipped | skipped | Readiness. No `on_ready` hook means ready after boot. A hook that returns false, raises, or returns after `AETHER_READY_TIMEOUT_MS` (default 1000) is **503**. A hook that never returns is not cancelled. Still **503** while draining |
| `GET /metrics` | skipped | **applied** | **applied** | Mounted only when `AETHER_METRICS` is on |
| `POST /__aether/shutdown` | skipped | **applied** | **applied** | Opt-in (`AETHER_SHUTDOWN_ROUTE=1`); network ACL and/or global guard |
| `/openapi.json`, `/docs` | applied | applied | applied | Normal app traffic |

TLS: both cert/key empty = HTTP; both set = TLS; exactly one set = boot error.

## Explicitly out of 1.0 core

- ORM / Postgres / MySQL drivers inside the Aether package
- Noxen / Pulse / Quartz / Sentinel adapters
- Gateway-class DDoS / global rate store
- GraphQL or gRPC router
- Decorator / `isinstance` Nest class model

Reference proof: sibling **[aether-demo](https://github.com/mburakmmm/aether-demo)**.

## 1.0 candidate checklist

- [x] Nox floor pinned (0.18.0 is ≥ 2.9.0; 0.17.4 stays ≥ 2.2.113)
- [x] Operations contract published (`docs/OPERATIONS.md`)
- [x] Public surface listed (this file)
- [x] Semver / breaking policy (`docs/SEMVER.md`)
- [x] Pin matrix recorded
- [ ] Dogfood (`aether-demo`) green on a clean machine for a sustained period
- [ ] Onaylı karşılaştırma benchmark (Gin/Axum/FastAPI) on an idle machine — **ölçüm kapısı**
- [ ] Tag `v1.0.0` after the above
