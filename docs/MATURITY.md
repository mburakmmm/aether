# Production maturity phases

Aether stays an HTTP API framework. ORM, GraphQL, gRPC, decorator DI, and a shared in-memory `dict` across workers are out of these phases.

Nox requires each `serve_multicore` factory to be a bare function in the same compilation unit as the call. Worker slots also reset module globals, so a build function stored on `aether.server` is not visible to other workers. The supported entry is therefore two files in the application package: `app.nox` (routes) and `runtime.nox` (listen loop).

## Faz 1 — Single entry

- [x] `aether new` writes `app.nox` for routes and `runtime.nox` for TLS, IPv6, and worker branches
- [x] `main.nox` only starts that loop
- [x] `aether.entry.boot_factory` is the worker boot used by in-repo servers

## Faz 2 — Liveness and readiness

- [x] `GET /health` stays the process liveness probe
- [x] `GET /ready` runs an application hook. No hook means ready after boot
- [x] Both skip global guards, pipes, and interceptors, and return 503 while draining

## Faz 3 — Trace

- [x] Accept a valid W3C `traceparent`, otherwise mint one
- [x] Put it on the response and on the request log next to `X-Request-Id`

## Faz 4 — OpenAPI contract

- [x] Bearer security scheme when the app enables bearer or JWT auth
- [x] Shared error response components for the stable HTTP errors

## Faz 5 — Drain window

- [x] Shrink the cross-worker gap below the 200 ms default as far as the file flag allows
- [x] A true cross-slot signal stays a Nox change

## Faz 6 — Freeze test

- [x] A test fails if the stable health, readiness, or error JSON keys change

## After 0.17.3

Trace ids are random bytes, not a UUIDv7 prefix. Uppercase `traceparent` hex is rejected. OpenAPI security is declared (`AETHER_OPENAPI_BEARER`, `RouteOptions.security`); a guard is not a scheme. The DTO name `Error` is reserved. `on_ready` failures and the readiness deadline are 503. A hook that never returns is still not cancelled. Dogfood, an approved comparison, and a 1.0 tag stay outside this list.

## Outside this package

Postgres, process-wide traces, an outbound HTTP client, and a shared quota or WebSocket bus stay separate packages. A 1.0 tag still waits on sustained dogfood and an approved comparison run.
