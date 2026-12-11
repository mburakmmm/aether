# Changelog

## 0.18.1 — 2026-12-11

- Scaffold `build` stays in `runtime.nox` and calls `app.build`. On Nox 2.9, taking a function from a module that imports a package is an `UndefinedVariable`, so `aether new` did not typecheck in 0.18.0

## 0.18.0 — 2026-12-11

Nox floor moves to **2.9.0**.

- `serve_multicore` grows the task pool to `AETHER_WORKERS` (max 64). `NOX_POOL_WORKERS` no longer has to match before process start
- In-process drain uses `nox.atomic.Event` via `handler_config`. The stopping file remains for an operator touch. Siblings that armed the handle see the drain on the next request. `aether new` factories call `boot_factory`, so those workers arm the same handle
- A body over `AETHER_MAX_BODY_BYTES` is a JSON 413 (`payload_too_large`) on HTTP/1.1, HTTP/2, and HTTP/3
- HTTP/3 may run with `AETHER_WORKERS>1` (`serve_multicore_tls`). Rate limit stays off: `peer_addr` is empty unless OpenSSL ≥ 4
- Single-worker `serve_ws` follows `ip_family` (Nox ≥ 2.8.2)
- `serve_multicore` accepts an imported factory name. A function parameter is still rejected, so the listen loop stays in the application package
- `nox.json` carries `version`, `repository`, `description`, `license`, `tags`, and `"publish": {"ref": "v{version}"}`. `noxc build` installs the CLI from `build.nox`; `noxc build test` runs the unit suite. A single file is still `noxc build <file.nox>`

## 0.17.4 — 2026-12-06

Nox floor stays **2.2.113**.

- Trace ids are 16 random bytes and parent ids are 8 random bytes. Uppercase hex in `traceparent` starts a new trace
- OpenAPI `bearerAuth` comes from `AETHER_OPENAPI_BEARER` or `RouteOptions.security` (`bearer`, `apiKey`, `none`). A guard does not select a scheme. `/docs` and `/openapi.json` follow that declaration. `/health` and `/ready` stay open
- The DTO name `Error` is reserved for the framework error schema
- An `on_ready` hook that raises is **503**. `AETHER_READY_TIMEOUT_MS` (default 1000) fails a hook that returns after the deadline. A hook that never returns is not cancelled

## 0.17.3 — 2026-12-06

Nox floor stays **2.2.113**.

- `GET /ready` is the readiness probe. `Application.on_ready` can return false. `GET /health` stays liveness
- `AETHER_TRACE=1` continues a valid W3C `traceparent` and puts it on the response and the request log
- OpenAPI error responses share an `Error` schema. Guarded operations and `AETHER_OPENAPI_BEARER=1` require `bearerAuth`. Probes stay open
- Drain poll default is 25 ms (`AETHER_STOP_POLL_MS`)
- `aether new` keeps routes in `app.nox` and the listen loop in `runtime.nox`. `main.nox` only starts it
- `aether.entry.boot_factory` boots one worker and returns the accept closure
- `AETHER_LIFECYCLE_DIR` parents are created before the stopping file is written
- Lifecycle poll and `await_workers_drained` use a monotonic clock
- `RateStore` rejects a non-positive cap; renewing the oldest window does not rebuild the key index
- `GET /health` has a regression test against a rejecting global interceptor
- HTTPS smoke also boots an app created by `aether new`

## 0.17.2 — 2026-12-01

Nox floor stays **2.2.113**.

- Partial TLS config (`AETHER_TLS_CERT` xor `AETHER_TLS_KEY`) fails boot; no silent HTTP fallback
- `GET /metrics` keeps global guards/pipes; skips only the built-in rate limiter; unmounted when `AETHER_METRICS=0`
- `GET /health` also skips global pipes and interceptors (LB probe contract)
- `RateStore` tracks the oldest window so a full store can refuse a new key without scanning when nothing has expired
- HTTPS smoke (`scripts/smoke_https.sh`) and a Windows CI job (unit subset + HTTP/scaffold)
- Docs: system-route and TLS policy in `OPERATIONS.md` / `API_1.0.md`

## 0.17.1 — 2026-11-30

Nox floor stays **2.2.113**.

- `rate_limit_interceptor` / `rate_limit_interceptor_capped` reject non-positive `max`, `window_ms`, and `max_buckets` (same rules as boot)
- `GET /health` and `GET /metrics` skip the built-in early rate limiter and global guards so an LB probe cannot become 429/401
- `POST /__aether/shutdown` skips only the early rate limiter; global guards still apply
- `aether new` scaffold includes TLS `serve*` branches (same shape as `examples/hello_api`)
- `docs/API_1.0.md` lists gateway, queue, cors, metrics, rate_limit, and container; system-route policy is documented in `docs/OPERATIONS.md`

## 0.17.0 — 2026-11-29

Nox floor **2.2.113** (published compiler; macOS arm64, Linux, and Windows archives exist). The suite was run with the installed `noxc 2.2.113`.

- Floor moves from **2.1.186** to **2.2.113**. Nox 2.1.195 shares one listen socket across `serve_multicore*` workers on macOS and Windows, so accept is no longer stuck on a single SO_REUSEPORT listener there. Linux keeps one SO_REUSEPORT socket per worker
- `AETHER_HOST` may be an IPv4 or IPv6 literal. It is passed to `nox.http.configure(bind_address=...)`. Empty and `0.0.0.0` still mean every interface. A hostname fails boot

## 0.16.0 — 2026-11-16

Nox floor stays **2.1.186**.

- `AETHER_RATE_LIMIT_MAX`, `AETHER_RATE_LIMIT_WINDOW_MS`, and `AETHER_RATE_LIMIT_MAX_BUCKETS` must be greater than 0 when the limiter is on. A zero window no longer clears every bucket
- A known rate-limit key is an index lookup. The bucket list is scanned only when a new key needs a free slot
- `AETHER_RATE_LIMIT_MAX_BUCKETS` defaults to 10000. The two-argument `rate_limit_interceptor` keeps that cap
- The release workflow fetches, typechecks, and requests the app created by the installed `aether new`

## 0.15.0 — 2026-11-16

Nox floor stays **2.1.186**.

- `AETHER_TRUST_X_FORWARDED_FOR` with `AETHER_REQUEST_HEADERS=0` fails boot
- The rate-limit key is a canonical IP. Two spellings of one address share a bucket. A hop that is not an IP is skipped
- A full `RateStore` refuses a new key. It does not drop a live counter. Expired windows still free their slots
- 404, 405, and CORS preflight do not spend the built-in quota. 401 and 422 do. The release workflow runs the installed `aether new` outside the tree

## 0.14.0 — 2026-11-16

Nox floor stays **2.1.186**.

- A trusted proxy's `X-Forwarded-For` client is the rightmost hop that is not itself a trusted proxy. Prepending an address no longer chooses the rate-limit bucket. `AETHER_TRUSTED_PROXIES` accepts an address or a CIDR. A bad entry fails boot
- `AETHER_RATE_LIMIT` runs before guards and pipes. A 401 or 422 spends the quota. User interceptors stay after those stages
- `handle_bare` still skips header parsing and now passes `req.peer_addr`, so the limiter can see the socket. The scaffold and `examples/hello_api` do this. The benchmark entry still omits the peer
- `scripts/smoke_scaffold.sh` runs in CI. The release workflow no longer rewrites the generated `nox.json` ref before fetch

## 0.13.0 — 2026-11-16

Nox floor stays **2.1.186**.

- `aether new` pins `github.com/mburakmmm/aether` at this version. The scaffold no longer asks for `v0.6.4`
- `AETHER_TRUST_X_FORWARDED_FOR` requires `AETHER_TRUSTED_PROXIES`. The forwarded header is used only when the TCP peer is on that list. A rate-limited request with no client identity is 429. `AETHER_HTTP3` and `AETHER_RATE_LIMIT` cannot be on together
- `docs/BENCHMARKS.md` records a 1/2/4/8 worker load. More workers did not raise throughput

## 0.12.0 — 2026-11-15

Nox floor stays **2.1.186**.

- `find_route_indexed` checks the method on routes outside GET, POST, PUT, and DELETE. `TRACE` on a `PATCH` path is 405. GET, POST, PUT, and DELETE are unchanged
- `AETHER_HOST` must be empty or `0.0.0.0`. Any other value fails boot. `serve*` still binds every interface
- OpenAPI schema type `bool` is `boolean`. Operation keys are the lowercased method, so `PATCH` is `patch` and does not collide with `get`
- `dispatch` calls `begin` and `finish` on every request. Request-id minting and the request log stay behind their own flags
- `aether new` and `aether version` work from a directory that is not the package root. The CLI searches the working directory, its parents, and `AETHER_ROOT`, then writes the embedded scaffold. The version is never `0.3.0`
- A draining server returns 503 before it decompresses the body. A bad `Content-Encoding` during drain is 503
- `RoomHub.join` stores the updated member list. List assignment copies, so a second join on an existing room was dropped
- Since Nox 2.1.112, hosted QBE uses the same M:N pool as LLVM when the program spawns or calls `serve_multicore`. Aether already sends `workers>1` through `serve_multicore` on both backends and requires `NOX_POOL_WORKERS` to match. Comments that said QBE ignores that variable are corrected
- `docs/BENCHMARKS.md` records a 30-second HTTP/1.1 load on this machine. Those numbers are not mixed into the historical tables

## 0.11.0 — 2026-11-15

Nox floor **2.1.186** (published compiler; macOS arm64, Linux, and Windows archives exist). `nox.json.dump` of a parsed `1.0` now writes `1.0`. The suite was run with the installed `noxc 2.1.186`.

- `AETHER_HTTP3=1` calls `nox.http.set_http3` before `serve_tls` / `serve_fd_tls`. QUIC listens on the same port and uses the same handler. OpenSSL 3.5 or newer is loaded at run time; without it Nox keeps HTTP/1.1 and HTTP/2. The flag requires TLS paths, `AETHER_WORKERS=1` (the UDP socket is not SO_REUSEPORT), and `AETHER_WS` off. `req.peer_addr` is empty on HTTP/3, so `AETHER_RATE_LIMIT` also requires `AETHER_TRUST_X_FORWARDED_FOR`. Benchmarks stay on HTTP/1.1
- Optional accelerators are separate modules. The core does not import them, so `noxclibs` is linked only by a program that imports the module. `import aether.engine_yyjson` plus `AETHER_JSON=yyjson` parses scalar request bodies with yyjson (the single-string echo path and flat string/number/bool objects). Nested, format, range, and pattern schemas stay on `nox.json` / `nox.validate` / `nox.regex`. Duplicate keys are still rejected. `import aether.engine_brotli`, `aether.engine_zstd`, or `aether.engine_lz4` plus `AETHER_BODY_CODECS=br,zstd,lz4` decompresses `Content-Encoding` before validation. With the list empty, dispatch does not look at that header. `nox.pcre2` is not wired: DTO patterns stay on `nox.regex`, and PCRE2’s dialect plus `dynamic_code` would change 422 sentences
- The benchmark entry imports `aether.engine_yyjson` so `AETHER_JSON=yyjson` can be measured. The default remains `std`

## 0.10.1 — 2026-11-12

Nox floor stays **2.1.52**.

- `jwt_bearer` reads the token with `nox.web.bearer_token`. Spaces around the token are trimmed. The static bearer guard still compares the whole header in constant time
- `HttpContext.header`, CORS `Origin`, and the stream `Origin` lookup go through `nox.web.header`. `peer_host` stays: `nox.web.client_ip` drops the last colon piece, which breaks a bare IPv6 address and a non-numeric port

## 0.10.0 — 2026-11-11

Nox floor **2.1.52** (published compiler; macOS arm64, Linux, and Windows archives exist). The suite and the limitation proofs were run with the installed `noxc 2.1.52`. Tags `v2.1.53`–`v2.1.55` are freestanding, WASM, and docs only, so they are not the pin. This revision is not published.

- `workers>1` passes a top-level `make_handle` / `make_handle_bare` to `serve_multicore*`. Nox 2.1.20 calls that factory once inside each worker. The factory calls `boot_with_config`, arms a drain fiber, and returns a closure that calls `dispatch_from_parts`. The fiber polls the stopping file so a worker that never accepts still runs `on_shutdown` and leaves the registry. `boot_for_serve` still validates in the parent and clears that slot when `workers>1`. A bare `serve(handle)` still boots through `dispatch_ensure`. The factory has to be a bare name in the application entry
- `nox.http.configure` takes `ip_family` (Nox 2.1.32): `0` IPv4, `1` dual-stack, `2` IPv6 only. `AETHER_IPV6=1` with `AETHER_WORKERS>1` uses that argument and `serve_multicore*`. Windows ignores the family. A single worker still uses `listen_v6` + `serve_fd`. `AETHER_IPV6` together with `AETHER_WS` and `AETHER_WORKERS=1` is still rejected, because single-worker `serve_ws` is IPv4
- Request ids and `boot_id` are `nox.uuid.uuid7` (Nox 2.1.7). Queue lease tokens and gateway connection ids stay `uuid4`
- Request-log elapsed time and in-memory rate-limit windows use `nox.time.monotonic_ns() // 1000000` (Nox 2.1.13). Queue leases and the lifecycle drain file stay on `now_ms`, because those values are compared across process restarts
- `nox.jwt.verify_claims` is not used. It skips a missing `exp` and applies one leeway to every time claim. Aether still requires `exp`, allows 60 seconds of future `iat`, and does not widen `exp`
- Not integrated, on purpose: a gRPC router, a second `nox.signal` handler beside HTTP SIGTERM, an `AtomicRef` drain flag, shared mutable `list`/`dict`, and class or method decorators as handlers. List assignment stays a copy. See `docs/NOX_LIMITATIONS.md`

## 0.9.0 — 2026-11-06

Nox floor **2.0.186** (published compiler; macOS arm64, Linux, and Windows archives exist). The suite was run with that `noxc`, not a newer local build.

- `boot_for_serve` calls `nox.http.configure` (body, header buffer, read timeout, connection cap, drain timeout) and `set_http2`. `AETHER_LOG_LEVEL` (`DEBUG|INFO|WARN|ERROR|OFF`) calls `nox.log.set_level` when it is set. An empty value does not. Unit tests use `boot_with_config` and do not change process HTTP limits
- A socket body above `AETHER_MAX_BODY_BYTES` (default 1 MiB) is Nox’s plain-text 413 and the handler is not called. Aether’s own check still applies when `dispatch` already has the body. Passing `0` keeps Nox’s 10 MiB default
- `dispatch_from_parts` takes `conn` (default 0). The full `handle` passes `req.conn`. `handle_bare` does not read `req.headers` or `req.peer_addr`
- `HttpContext.stream` / `sse` / `finish_stream`. Headers that must hit the wire (security, request id, CORS) are merged before `request.stream`. With `conn == 0`, `finish_stream` joins `stream.sent` so tests see the body. The placeholder status is the status passed to `stream`
- `with_cookie` / `expire_cookie` use `nox.web` and `nox.http.multi`, so each cookie is its own `Set-Cookie`. `HttpContext.cookie` reads the request `Cookie` header. An unsafe name or value is 400
- Security headers (`nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer`) are on in production and off otherwise. `AETHER_SECURITY_HEADERS` overrides. They do not replace a header the handler already set
- `POST /__aether/shutdown` still calls `begin_shutdown` and keeps listening, so `/ping` and `/health` return 503. `request_shutdown(port)` writes that same file and then calls `nox.http.shutdown()`, which stops accept and makes `serve*` return after the drain timeout. SIGTERM stops accept without writing the file; `finalize_serve` writes it when `serve*` returns
- Benchmarks force HTTP/1.1 (`cfg.http2 = False` and `AETHER_HTTP2=0`). wrk does not speak HTTP/2. Result tables were not remeasured
- Qualified type annotations typecheck on this floor, including `aether.context.HttpContext`. `class_init_param_type` still returns a mangled name, so DI stays closures. `serve_multicore` still rejects closures and still listens on IPv4. See `docs/NOX_LIMITATIONS.md`

## 0.8.2 — 2026-10-29

Nox floor **2.0.63** (latest published compiler). Reviewed source through **2.0.68**. `v2.0.64`–`v2.0.68` are tagged without a release archive, so CI installs **v2.0.63**.

- `uri` fields go through `nox.url.parse`. The scheme must be `http` or `https` and the host must be present, so `http://[::1]:8080/` is valid and `http://` is not. The 422 sentence stays `field '<name>' is not a valid uri`
- `int()` / `float()` strip surrounding ASCII space (2.0.30), so a query number such as `%203` passes
- String schemas can call `pattern`, `min_length`, and `max_length`. Matching and the 422 sentences come from `nox.validate` / `nox.regex` (unanchored `is_match`). An invalid pattern fails when the schema is built. OpenAPI emits `pattern`, `minLength`, and `maxLength`
- `aether.logx` replaces secret field values (`password`, `token`, `authorization`, …) and runs `nox.log.mask_assignments` on the line. Access logs use the same mask
- `serve` call shapes are unchanged. Generators, mixins, `@property`, and `*args` do not replace an Aether API. There is no outbound HTTP client wrapper; apps call `nox.http.request`

## 0.8.1 — 2026-10-12

Nox floor **2.0.7** (latest published compiler). Reviewed 2.0.1 through 2.0.8.

- 2.0.1 made stdlib exception text English. The single-field body fast path now uses the same `nox.validate` sentences (`expected a JSON object`, `missing required field`, `expected type`). Format and range errors come from `nox.validate` and are English as well. `uri` stays Aether-only, in the same wording
- `nox.http` listen and client errors, TLS context logs, WebSocket errors, and the `serve*` handler diagnostics are English too. Call shapes are unchanged. Query validation forwards `nox.url` messages (`missing query parameter`, `invalid bool value for query parameter`). The runtime still drops a body above 10 MiB and stalls a read or write after 30s, before Aether can return 413
- 2.0.2–2.0.8 (known-target escape, list-index strength reduction, hosted riscv64, NNI list/dict, cross-file navigation) do not change an Aether call. 2.0.8 is tagged; its binary release is not published yet, so CI installs **v2.0.7**

## 0.8.0 — 2026-10-11

Nox floor **2.0.0**. LLVM is the default `noxc` backend; QBE is `--backend qbe`.

- `workers>1` still calls `serve_multicore` on both backends. On LLVM that call joins the process M:N pool, so `NOX_POOL_WORKERS` must equal `AETHER_WORKERS` before the process starts. `require_pool_env` rejects a mismatch instead of listening on fewer workers than requested
- `apply_pool_workers` still only affects child processes
- A body schema that is a single required string skips `ValidatedBody` and `nox.validate`: one `nox.json.parse`, then `input_str` reads the cached field. `json_ok_field` writes that one field without a dict. Nested, format, range, and multi-field schemas still use `nox.validate`

## 0.7.2 — 2026-10-08

Nox floor **1.171.2**. Nox 1.171 removed the old `nox.json` names. Aether calls `parse`, `dump`, and `dump_string`.

## 0.7.1 — 2026-10-07

Nox floor **1.142.24**.

- `AETHER_IPV6=1` listens with `nox.http.listen_v6` and `serve_fd` (`AETHER_IPV6_ONLY` sets `v6_only`). `AETHER_WORKERS>1` and `AETHER_WS` reject that mode because `serve_multicore` still binds IPv4
- `client_ip()` returns the host from `peer_addr` (`a.b.c.d:port` and `[ipv6]:port`)
- Route lists use chained `append` (`table.routes.append`, `app.route_table.routes.append`)
- `--release` decorator metadata is available from Nox 1.142.7. No Aether API change

## 0.7.0 — 2026-10-06

Nox floor **1.142.2**. Adopt stdlib that closed the Aether limitation list in Nox 1.125–1.142. Unpublished 0.6.6 drain and peer work ships here.

- CI / release install `NOX_VERSION=v1.142.2`
- `aether.jwt` signs and verifies with `nox.jwt` and still enforces exp, nbf, and iat
- `aether.base64` delegates to `nox.base64`
- `error_json` includes `Exception.line`
- `DtoSchema` registers nested objects, typed arrays, min/max, and email/uuid format on `nox.validate.Schema`. `uri` stays in Aether
- Query schemas accept string, number, and bool (`nox.url.query_float` / `query_bool`). Headers stay strings
- Multi-key `encode_str_map` uses `nox.json.JsonWriter`. One key stays a concatenation
- `run_pipes` / `run_guards` call `list[i](ctx)`. Bound methods are valid handlers (`m.get(path, ctl.show)`)
- `is_stopping` caches the drain stat for `AETHER_STOP_POLL_MS` (default 200). `begin_shutdown` / `clear_shutdown` publish on the calling worker immediately
- `dispatch_from_parts` takes `peer_addr`. `HttpContext.client_ip()` uses it unless trusted `X-Forwarded-For` is set
- Bench harness adds **Axum** (`benchmarks/axum`)
- Still open: dotted type annotations; `serve_multicore*` closures; object sharing beyond `nox.atomic`. See `docs/NOX_LIMITATIONS.md`

## 0.6.5 — 2026-08-14

Serve entrypoints + coordinated graceful drain.

- `boot_for_serve(cfg, build)`: validate once; when `workers>1` `release_bound()` so no idle parent AppBind (siblings still boot via `dispatch_ensure`)
- `finalize_serve(cfg)`: set process drain flag + `release_bound` after `serve*` returns
- `shutdown_bound()`: slot-local hooks, keeps closed Application bound (no rebuild during drain); `release_bound()` clears AppBind
- `aether.lifecycle`: file-backed stopping flag + per-worker registry (`/tmp/aether-life-<port>/…` or `AETHER_LIFECYCLE_DIR/<port>/…`)
- While stopping: request traffic → **503** then slot-local `on_shutdown`; `/health` → 503
- Opt-in `POST /__aether/shutdown` (`AETHER_SHUTDOWN_ROUTE=1`); `await_workers_drained`
- Scaffolds / hello_api / benches use `boot_for_serve` + `finalize_serve`; see `docs/SCOPE.md`


## 0.6.4 — 2026-08-14

Worker-local Application semantics (proven) + boot correctness.

- Document **Application / Worker / Request** scopes (`docs/SCOPE.md`); fix AppBind comments that claimed `--release` shared Application
- `build()` must be idempotent; parent boot does not fill sibling worker slots; `shutdown_bound` is slot-local
- `Metrics.to_json` includes `"scope":"worker"`; rate-limit docs describe N×max effective cap
- Boot rejects param **route-shape** collisions (`GET /users/:id` vs `GET /users/:name`)
- Recompute `route_key` / `is_static` after pattern normalize
- Worker AppBind probe (`benchmarks/worker_probe`, `scripts/smoke_worker_bind.sh`) in CI

## 0.6.3 — 2026-08-14

Nox 1.29.8 floor; restore `--release` `serve_multicore`; close remaining Aether echo tax (G2 + A1–A7).

- Floor Nox **1.29.8** (1.29.5 steal; 1.29.6 TLS; 1.29.8 `nox.json.decode` threadlocal arena)
- Remove `AETHER_LLVM`: `workers>1` → `serve_multicore` on QBE and `--release`
- Still export `NOX_POOL_WORKERS=$AETHER_WORKERS` before exec
- **G2 Aether path:** `ValidatedBody` keeps decoded `JsonValue` (no parallel-array re-walk); skip `validate_value` extra field pass when `schema.flat()` suffices; single-field `encode_str_map` fast path
- **A1:** Static routes match with exact `pattern == path` (no `split`) before param patterns
- **A2:** Path normalized once in `dispatch`; passed into `find_route_indexed` + `HttpContext`
- **A3:** `ValidatedBody` lazy via shared `_EMPTY_BODY` sentinel (ping allocates none)
- **A4:** TaskLocal `begin`/`finish` only when `request_id` or `log_requests`; `EMPTY_VALUES` + COW `set_request_value`
- **A5:** `Config.metrics` + `AETHER_METRICS` (bench/smokes set `0`; status counters opt-out)
- **A6:** `RouteDef.route_key` / `is_static` computed at route construction
- **A7:** Shared `_JSON_HEADERS` for `json()`; `apply_headers` copy-on-write
- Echo microbench (`--release`, isolated): ~114k → ~170k (G2) → **~177k** (A1–A7) req/s; ping **~224k**

## 0.6.2 — 2026-08-13

Nox 1.29.4 floor + `--release` listen path.

- Floor Nox **1.29.4** (CI `NOX_VERSION=v1.29.4`; SO_REUSEPORT per `serve_multicore` worker)
- `--release` never calls `serve_multicore`: `AETHER_LLVM=1` (`./run-release.sh`) uses a single `nox.http.serve` so the M:N pool can steal. 1.29.4 flatten + SO_REUSEPORT opened N accept loops inside the pool (8-worker ping collapsed)
- QBE `workers>1` still uses `serve_multicore` (`aether.server.use_os_workers`)

## 0.6.1 — 2026-08-13

Aether-side PERF_GAPS (G1–G3) + Nox 1.29.3 floor.

- Floor Nox **1.29.3** (CI `NOX_VERSION=v1.29.3`; 1.29.2 TCP_NODELAY + 1.29.3 lock-free ARC free-lists under `--release` multicore)
- `NOX_POOL_WORKERS` must be in the **process environment before exec** (`scripts/aether_env.sh`, scaffold `run.sh`). `apply_pool_workers` / `set_var` cannot resize the `--release` `$main` pool
- Validation pipe hands the decoded `JsonValue` to `ValidatedBody` (one `nox.json.decode` per body)
- `json_ok_str` / `encode_str_map` via `nox.strings.join`; finalize mutates headers in place (`apply_headers`)
- `dispatch_from_parts` + optional `handle_bare` so Nox can skip `iterateHeaders` when `AETHER_REQUEST_HEADERS=0`
- `AETHER_REQUEST_ID=0` skips `uuid4` + `X-Request-Id`

## 0.6.0 — 2026-08-13

Nox ≥ 1.29.0 dual runtime.

- Floor Nox **1.29.0** (CI `NOX_VERSION=v1.29.0`)
- `apply_pool_workers(cfg)` maps `AETHER_WORKERS` → `NOX_POOL_WORKERS` (`serve_multicore` flatten under `--release`)
- Production path: `noxc build --release` (macOS/arm64 LLVM M:N); `noxc run` remains QBE / shared-nothing
- macOS CI job: `scripts/smoke_http_release.sh`
- In-memory `RateStore` documented as not thread-safe under `--release` multicore
- Bench table: QBE vs `--release` vs Nest vs Gin

## 0.5.0 — 2026-07-31

Supported multicore via per-worker ensure-boot.

- `ensure_bound` / `dispatch_ensure(req, cfg, build)` — each `serve_multicore` worker boots its own `AppBind`
- Scaffolds / examples / bench use `dispatch_ensure` (safe for workers=1 and workers>1)
- Multicore HTTP smoke (`scripts/smoke_http_multicore.sh`, `AETHER_WORKERS=2`)
- Docs: multicore is opt-in supported (default still 1); in-memory state remains worker-local

## 0.4.4 — 2026-07-31

Hardening follow-up (fingerprint, reclaim batching, release smoke).

- DTO fingerprint is field-order independent; nested shapes included; nested always queued for collision checks
- `reclaim_stale_batch(db, stale_ms, limit)` (default 500) + broader rollback on reclaim errors
- Two-connection file-backed queue contention + batch-limit tests
- Route patterns normalized at boot (`/users` vs `/users/` → duplicate)
- `docs/RELEASE.md` lock-commit rule; tag-triggered remote install/scaffold workflow

## 0.4.3 — 2026-07-31

Production hardening (queue reclaim + boot validation + release refs).

- `reclaim_stale` under `BEGIN IMMEDIATE`; UPDATE requires matching `lease_token` + `updated_at_ms < cutoff` + `changes == 1`
- Boot mounts framework routes **before** duplicate validation (user `/health` etc. collide at boot)
- Duplicate DTO schema names with different shapes raise at boot
- `scripts/check_release_refs.sh` + package-install smoke; tag only after `nox.lock` matches `VERSION`

## 0.4.2 — 2026-07-31

Production correctness (no new feature surface).

- `effective_workers` / production default **1** (AppBind unsafe under multicore until per-worker boot)
- Queue `complete`/`fail` require UPDATE changes == 1 (no false success after another worker completes)
- Route metrics keys use `METHOD + pattern` (not raw path) to bound cardinality
- `RateStore` is per-interceptor instance (not process-global)
- `ValidatedBody` parses once; `HttpContext.validated_body()` caches per request
- Query/header pipes reject non-string schema fields at registration
- Bearer / API key / JWT guards use constant-time compare + generic 401 messages
- CI HTTP smoke (`scripts/smoke_http.sh`)

## 0.4.1 — 2026-07-31

Hot-path performance (production-safe).

- Production CORS default **off** (empty); set `AETHER_CORS_ORIGINS` to enable (`*` or allowlist). Dev/test still default `*`
- `*` CORS skips `Origin` header read; finalize applies `X-Request-Id` + CORS in **one** header copy (`with_headers`)
- Lazy query parse (`HttpContext.ensure_query`)
- Route hit metrics opt-in via `AETHER_METRICS_ROUTES` (off in production by default; status counters always on)
- Method-bucket route index + empty guard/pipe/interceptor short-circuit
- Dispatch no longer allocates a dummy 500 on every request

## 0.4.0 — 2026-07-31

Query/header validation, JWT HS256 primitives, queue docs, cross-stack benchmarks.

- Query + header DTO pipes via `RouteOptions` (`has_query` / `has_headers`) + OpenAPI `parameters`
- `aether.base64` + `aether.jwt` (HS256); `jwt_bearer(secret)` guard; `ctx.jwt_claims()`
- `ctx.query_json` / `ctx.header_json` after validation pipes
- `bind` / `dispatch_bound` / `shutdown_bound` — serve handlers must not close over `Application` (Nox codegen)
- Queue at-least-once / lease semantics: [docs/QUEUE.md](docs/QUEUE.md)
- Benchmarks: Aether vs NestJS vs Gin — [docs/BENCHMARKS.md](docs/BENCHMARKS.md), `benchmarks/`
- Nox limitations §§16–19 (base64/JWT, string query maps, hot-path JSON, serve+Application capture)

## 0.3.0 — 2026-07-31

API ergonomics and safer gateway defaults.

- `ValidatedBody` / `ctx.input_str|int|bool` / `ctx.validated_body()`
- `RouteOptions` + `m.route(method, path, handler, opts)`
- Guards: `api_key_header`, `require_header` (plus existing bearer)
- `aether.logx` structured JSON logs
- Metrics include per-route hit counts
- OpenAPI: standard 4xx/5xx responses + `bearerAuth` / `apiKeyAuth` schemes
- WebSocket rooms opt-in (`enable_rooms` + `set_room_auth`); message size limit

## 0.2.1 — 2026-07-31

Correctness hardening (no new feature surface).

- Response finalizers always apply `X-Request-Id` + CORS (error and success)
- Interceptor early-return unwinds only entered frames (`entered_count`)
- Request-scoped values moved to TaskLocal `RequestState` (Container is names-only)
- Production rate-limit default **off**; empty client IP skips limiting; bucket eviction
- CORS allowlist + `Vary: Origin`; single OPTIONS path in `dispatch`
- Metrics are per-`Application` (not process-global)
- Boot rejects duplicate routes; provider name duplicates rejected
- Queue lease tokens on reserve/complete/fail; reclaim increments lease failures → DLQ
- Docs: DI/`provide(name)` wording aligned in `NOX_LIMITATIONS.md`

## 0.2.0 — 2026-07-31

Hardening and Nest-shaped API surface for production HTTP services.

- Modules: `prefix`, `import_module`, `put_body` / `delete_documented`, exception filters
- HTTP: CORS, body limit (413), rate limit (429), 405, trailing-slash normalize, interceptor short-circuit
- Context: case-insensitive headers, query helpers, opt-in `trust_x_forwarded_for` → `client_ip`
- DTO: runtime `email` / `uuid` / `uri` formats and number ranges
- OpenAPI: nested `$ref`, success status codes, Swagger UI at `/docs`
- Queue: stale `running` reclaim, DLQ list / requeue / `mark_dead`
- Gateway: rooms, broadcast, token auth helper; template `ws.nox`
- Metrics at `/metrics`; CLI reads `VERSION`; hello_api CRUD under `/api`

## 0.1.0

Initial Aether release: application boot, modules, closure DI, guards/pipes/interceptors, DTO, OpenAPI, gateway, queue, CLI scaffold.
