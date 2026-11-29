# Benchmarks: Aether vs NestJS vs Gin vs Axum

Same workload, same machine, `wrk` load generator.

## Workload

| Route | Behavior |
|-------|----------|
| `GET /ping` | `{"pong":true}` |
| `POST /echo` | body `{"msg":"..."}` → `{"msg":"..."}` (validated where the stack supports it) |

Implementations:

- **Aether QBE** — `noxc run --backend qbe benchmarks/aether/main.nox` (`dispatch_from_parts` / `handle_bare`; `AETHER_WORKERS=1`, `NOX_POOL_WORKERS=1`). Plain `noxc run` is LLVM
- **Aether `--release`** — `noxc build --release` (Nox 1.104.0 LLVM M:N, macOS/arm64; process-env `NOX_POOL_WORKERS`)
- **NestJS** — `@nestjs/platform-express` (`benchmarks/nestjs`)
- **Gin** — `github.com/gin-gonic/gin` release mode (`benchmarks/gin`)
- **Axum** — `axum` + Tokio multi-thread, `cargo build --release` (`benchmarks/axum`)

## How to run

```sh
chmod +x benchmarks/run.sh
# optional: DURATION=30s CONNECTIONS=100
./benchmarks/run.sh
```

Requires: `wrk`, `curl`, `noxc`, Go, Node/npm, Rust (`cargo`).

Raw wrk logs land in `benchmarks/results/*.txt` (gitignored).

### 1.0 comparison package (onaylı makine)

Aether **0.17+ / 1.0 aday** karşılaştırması aynı `benchmarks/run.sh` + aynı wrk ayarları ile yapılır. **Kapı:** yalnız sen “makine boş, ölçüm yap” dedikten sonra. Sonuçlar bu dosyaya yeni bir “same-session” tablosu olarak eklenir; eski tablolar tarihsel kalır. FastAPI satırı istenirse aynı ping/echo sözleşmesiyle `benchmarks/` altına eklenir — ölçümden önce, çekirdeğe değil bench klasörüne.

## Fairness notes

- Nest uses the default Express adapter (common Nest production path).
- Gin uses the Go scheduler (all cores). Axum uses Tokio’s default multi-thread runtime (all cores). Aether stays at `AETHER_WORKERS=1` unless you set it. That matches the existing Gin comparison: default production shape of each stack, not a pinned core count.
- Axum `POST /echo` uses the `Json` extractor. A missing `msg` is **422**, same class as Gin’s `binding:"required"`.
- Historical result tables below do not include Axum until a same-session run.
- Aether runs with `AETHER_OPENAPI=0`, `AETHER_LOG_REQUESTS=0`, production CORS default off, route metrics off.
- The Aether bench binary imports `aether.engine_yyjson`. `AETHER_JSON` still defaults to `std`. Set `AETHER_JSON=yyjson` to time the scalar echo parser. `GET /ping` does not use it. Do not compare that run with the historical `std` tables. `AETHER_HTTP3` stays off; wrk is HTTP/1.1.
- Default `AETHER_WORKERS=1` for fair single-process comparison. See `docs/PERF.md` for QBE vs `--release`.
- Query/header validation and JWT are **not** on the ping/echo hot path.
- `--release` is measured **after** stopping the QBE server (two Aether processes on one machine can SIGSEGV the LLVM binary).

## Load record (2026-11-15)

`scripts/smoke_load.sh`, `wrk -t4 -c40 -d30s --latency`, HTTP/1.1, `noxc` 2.1.186, this machine. `AETHER_JSON` stayed `std`. Non-2xx responses were 0. Socket read errors were 0 on Aether and on a bare Nox ping, so this run did not reproduce the older wrk read-error row. These numbers are not rows in the historical tables below.

The first pass of this table was taken while other Nox processes were still running. The figures below are the rerun with no Nox server listening. One-minute load was still 3.8 at the start and 4.5 at the end, from the window server, Spotlight, Cursor, and Antigravity. It is not an idle-machine number.

| Run | Ping req/s | Ping p99 | Echo req/s | Echo p99 |
|-----|------------|----------|------------|----------|
| LLVM, workers=1 | 212876 | 679us | 179556 | 760us |
| LLVM, workers=4 | 176232 | 849us | 183973 | 780us |
| `--release`, workers=1 | 150866 | 0.97ms | 144941 | 0.85ms |
| QBE, workers=1 | 170588 | 777us | 146356 | 787us |

Bare Nox ping on the same settings: LLVM 227633 req/s (p99 629us), `--release` 182344 (p99 672us), QBE 201561 (p99 523us). The workers=4 probe answered with one `boot_id`. Accept stayed on one worker. `scripts/smoke_worker_bind.sh` remains the check that more than one worker boots.

## Scale record (2026-11-16)

`scripts/smoke_scale.sh`, `wrk -t4 -c40 -d20s --latency`, HTTP/1.1, LLVM `noxc run`, 10 CPUs. Non-2xx and read errors were 0. CPU is the maximum `ps` percent of the listen process, sampled once a second during that wrk. `boot_ids` counts distinct ids seen on `/__worker` while the probe was under the same wrk. This is not an idle-machine number and it is not a row in the historical tables.

| Workers | Ping req/s | Ping p99 | Ping CPU | Echo req/s | Echo p99 | Echo CPU | Probe boot ids |
|---------|------------|----------|----------|------------|----------|----------|----------------|
| 1 | 218970 | 502us | 99 | 188328 | 514us | 99 | 1 |
| 2 | 216395 | 410us | 198 | 203320 | 478us | 198 | 1 |
| 4 | 202767 | 515us | 296 | 190227 | 533us | 295 | 1 |
| 8 | 198956 | 513us | 296 | 189052 | 544us | 393 | 2 |

Adding workers did not raise throughput. The listen process used more CPU. Accept stayed on one worker at 1, 2, and 4, and two workers appeared at 8. The extra workers are running. They are not taking the wrk connections. That run was on Nox **2.1.186**, before Nox **2.1.195** shared one listen socket across macOS/Windows `serve_multicore*` workers. Superseded for the current floor by the **2026-11-30** scale record below. `scripts/smoke_worker_bind.sh` still checks that more than one worker boots when requests are spread on purpose.

## Scale record (2026-11-30)

`scripts/smoke_scale.sh`, `wrk -t4 -c40 -d20s --latency`, HTTP/1.1, LLVM `noxc run`, Aether **0.17.0** tree, `noxc` **2.2.114** (floor ≥ 2.2.113), 10 CPUs. Non-2xx and read errors were 0. CPU is the maximum `ps` percent of the listen process, sampled once a second during that wrk. `boot_ids` counts distinct ids seen on `/__worker` while the probe was under the same wrk. Load averages at the end of the run were about 6 / 5 / 10 — not a fully idle machine. Raw summary: `benchmarks/results/scale-20261130-000732.txt`.

| Workers | Ping req/s | Ping p99 | Ping CPU | Echo req/s | Echo p99 | Echo CPU | Probe boot ids |
|---------|------------|----------|----------|------------|----------|----------|----------------|
| 1 | 185565 | 479us | 100 | 162883 | 493us | 100 | 1 |
| 2 | 174809 | 436us | 184 | 166580 | 432us | 190 | 2 |
| 4 | 153895 | 406us | 268 | 145675 | 416us | 278 | 4 |
| 8 | 135573 | 400us | 283 | 130180 | 404us | 296 | 8 |

**Accept:** Shared listen (Nox ≥ 2.1.195 on macOS) works. Probe `boot_ids` equal the worker count at every step — unlike the 2026-11-16 row where accept stuck on one worker until 8. Workers are taking wrk connections.

**Throughput:** Adding workers still does **not** raise ping/echo RPS under this wrk shape; RPS falls while CPU rises. Multicore is useful when mutable state is external and you want accept/concurrency spread, not as a free RPS multiplier on a single process.

**Product decision:** Default production shape stays `AETHER_WORKERS=1` (and `NOX_POOL_WORKERS=1`) behind a load balancer for horizontal scale. Keep `workers>1` only when services are external and you accept worker-local rate/metrics. The 2026-11-16 table remains historical.

## Results

### 2026-10-04 same-session (`wrk -t4 -c40 -d8s`, darwin arm64, noxc 1.126.0)

All four servers ran together. Aether is QBE, `AETHER_WORKERS=1`. Gin and Axum use every core. `--release` did not run: `noxc build --release` exits with the generic unsupported-structure codegen error on this compiler.

| Target | GET /ping req/s | POST /echo req/s |
|--------|----------------:|-----------------:|
| Axum (Tokio multi-thread) | **206 452** | **203 188** |
| Gin | 193 169 | 184 062 |
| Aether QBE (`workers=1`) | 155 267 | 116 402 |
| NestJS Express | 64 417 | 50 442 |

Aether still reports `wrk` socket read errors (ping 1237, echo 921). The other three stacks report none. Echo/ping: Axum **0.98×**, Gin **0.95×**, Aether **0.75×**, Nest **0.78×**.

### 0.6.6 + Nox 1.104.0 (`wrk -t4 -c40 -d8s`, darwin arm64)

Isolated Aether (Nest/Gin not running). Fair flags: `NOX_POOL_WORKERS=1`, `AETHER_REQUEST_ID=0`, `AETHER_REQUEST_HEADERS=0`, `AETHER_METRICS=0`, `AETHER_METRICS_ROUTES=0`. Measured 2026-09-27 on the same class of machine as the 0.6.3 tables.

| Target | GET /ping req/s | POST /echo req/s |
|--------|----------------:|-----------------:|
| Aether QBE (`workers=1`) | **156 305** | **130 595** |
| **Aether `--release` (`workers=1`)** | **158 667** | **132 863** |

QBE and `--release` stay within ~2%. Versus the isolated 0.6.3 / Nox 1.29.8 row (ping ~224k, echo ~177k) this session is lower on both routes. Aether hot-path code did not change in 0.6.6; the delta is the Nox 1.104.0 runtime plus this machine’s load. `wrk` socket read errors are still present (~1.0k–1.3k per 8s). Nest/Gin were not remeasured.

### 0.6.3 + Nox 1.29.8 + G2 + A1–A7 (`wrk -t4 -c40 -d8s`, darwin arm64) — historical

Isolated Aether (Nest/Gin stopped). Fair flags: `NOX_POOL_WORKERS=1`, `AETHER_REQUEST_ID=0`, `AETHER_REQUEST_HEADERS=0`, `AETHER_METRICS=0`, `AETHER_METRICS_ROUTES=0`.

| Target | GET /ping req/s | POST /echo req/s |
|--------|----------------:|-----------------:|
| Aether QBE (`workers=1`) | **223 000** | **174 607** |
| **Aether `--release` (`workers=1`)** | **223 755** | **177 003** |

vs **prior same-session G2-only isolated** (ping 208k / 203k, echo 163k / 170k): QBE ping **+7%**, QBE echo **+7%**, `--release` ping **+10%**, `--release` echo **+4%**. A1–A7 (static exact-match, path once, lazy body, TaskLocal slim, metrics off, precomputed `route_key`, shared JSON headers) moved the needle on both ping and echo.

Same-session fair table vs Nest/Gin (concurrent servers; absolute RPS noisier — prefer isolated for Aether absolutes):

| Target | GET /ping req/s | POST /echo req/s |
|--------|----------------:|-----------------:|
| Aether QBE | 226 320 | 168 545 |
| NestJS Express | 65 168 | 51 293 |
| Gin | 186 473 | 167 323 |

Gin/Aether echo ≈ **0.99×–1.02×** (isolated Aether echo 177k vs prior fair Gin ~174k). Remaining delta vs a bare binder is Nest-style DTO validate + field extract + re-encode. `wrk` socket read errors remain Aether-only (G4).

### 0.6.3 + Nox 1.29.8 + Aether G2 path (pre–A1–A7) — historical

Isolated Aether. Flags: `NOX_POOL_WORKERS=1`, `AETHER_REQUEST_ID=0`, `AETHER_REQUEST_HEADERS=0`.

| Target | GET /ping req/s | POST /echo req/s |
|--------|----------------:|-----------------:|
| Aether QBE (`workers=1`) | 208 213 | **163 343** |
| **Aether `--release` (`workers=1`)** | **202 562** | **169 672** |

Same-session fair table vs Nest/Gin (concurrent servers; absolute RPS noisier):

| Target | GET /ping req/s | POST /echo req/s |
|--------|----------------:|-----------------:|
| Aether QBE | 210 389 | 168 204 |
| NestJS Express | 64 438 | 50 894 |
| Gin | 189 504 | 173 658 |

vs **prior 0.6.3 / 1.29.8 before Aether G2 path** (`--release` echo 114k): echo **+49%**; ping↔echo drop **−46% → −16%**. Gin/Aether echo ≈ **1.02×–1.09×** (was 1.63×).

Notes:

- Bare `nox.http`+`nox.json` ping≈echo after 1.29.8; the previous Aether-only tax was `_ingest` re-walk + always-on extra validate pass + multi-part encode for one field.
- `wrk` socket read errors remain Aether-only. — G4.

### 0.6.3 + Nox 1.29.8 (decode only, pre–Aether G2 path) — historical

| Target | GET /ping req/s | POST /echo req/s |
|--------|----------------:|-----------------:|
| Aether QBE (`workers=1`) | 199 015 | 106 417 |
| **Aether `--release` (`workers=1`)** | **210 165** | **113 592** |
| NestJS Express | 65 603 | 51 712 |
| Gin | 192 403 | 185 482 |

Gin/echo **1.63×**. Ping→echo drop ~−46%.

### 0.6.3 + Nox 1.29.6 (`wrk -t4 -c40 -d8s`, darwin arm64) — historical

Same Aether hot path as 0.6.2. Nox **1.29.6** (1.29.5 stealable connection fibers + 1.29.6 TLS fix). Fairness flags: `NOX_POOL_WORKERS=1`, `AETHER_REQUEST_ID=0`, `AETHER_REQUEST_HEADERS=0`. `workers>1` → `serve_multicore` on both runtimes (no `AETHER_LLVM`).

| Target | GET /ping req/s | POST /echo req/s |
|--------|----------------:|-----------------:|
| Aether QBE (`workers=1`) | 206 956 | 89 940 |
| **Aether `--release` (`workers=1`)** | **207 402** | **91 019** |
| NestJS Express | 65 412 | 50 969 |
| Gin | 191 539 | 185 185 |

Extra: `--release` 8w (`serve_multicore`, steal) ping 66 382, echo 90 460.

### 0.6.2 + Nox 1.29.4 (`wrk -t4 -c40 -d8s`, darwin arm64) — historical

Same Aether hot path as 0.6.1. Nox **1.29.4** (`serve_multicore` SO_REUSEPORT). Fairness flags unchanged: `NOX_POOL_WORKERS=1`, `AETHER_REQUEST_ID=0`, `AETHER_REQUEST_HEADERS=0`. `--release` used `AETHER_LLVM=1` → single `serve()` (workaround, removed in 0.6.3).

| Target | GET /ping req/s | POST /echo req/s |
|--------|----------------:|-----------------:|
| Aether QBE (`workers=1`) | 206 199 | 89 096 |
| **Aether `--release` (`workers=1`)** | **209 364** | **90 908** |
| NestJS Express | 64 394 | 51 546 |
| Gin | 192 468 | 186 202 |

Extra: QBE 8w 204 055 / 86 467; `--release` 8w (`AETHER_LLVM=1`) 49 776 / 48 843.

### 0.6.1 + Nox 1.29.3 (`wrk -t4 -c40 -d8s`, darwin arm64) — historical

Same Aether code as 0.6.1. Nox **1.29.3** (lock-free ARC `pool_free_lists` under `--release`). Flags unchanged: `NOX_POOL_WORKERS=1`, `AETHER_REQUEST_ID=0`, `AETHER_REQUEST_HEADERS=0`.

| Target | GET /ping req/s | POST /echo req/s |
|--------|----------------:|-----------------:|
| **Aether QBE** (`workers=1`) | **209 226** | **94 342** |
| Aether `--release` (`workers=1`) | 206 284 | 89 782 |
| NestJS Express | 66 975 | 51 532 |
| Gin | 196 243 | 186 348 |

Aether `--release` **8 workers** (same wrk, `NOX_POOL_WORKERS=8`; not in the fairness table): ping **143 574**, echo **94 066**. Ping falls vs 1 worker at c=40 (tiny handler + steal tax). Echo ~+5% vs 1-worker `--release`.

vs **0.6.1 / Nox 1.29.2** (same machine/flags): QBE ping +3%, echo +7%; `--release` ping +10%, echo +3%; Gin ping +4%, echo +5%. QBE path is unchanged in 1.29.3 (changelog); workers=1 `--release` has no cross-worker free-list contention — treat the bump as noise except the 8-worker row, which is the 1.29.3 target.

Notes:

- QBE ping still **beats Gin** (209k vs 196k). Echo still ~2.0× behind Gin (94k vs 186k) — G2.
- `--release` workers=1 stays within ~1.01× of QBE ping. 1.29.3 does **not** require Aether code changes; it removes inverse scaling on `--release` JSON when `AETHER_WORKERS>1`.
- `wrk` socket read errors remain Aether-only (QBE ping 1678 / echo 749; `--release` ping 1648 / echo 712; w8 ping 1146 / echo 741). Nest/Gin 0.

### 0.6.1 (`wrk -t4 -c40 -d8s`, darwin arm64, Nox 1.29.2) — historical

Same flags as 0.6.0. Aether: `NOX_POOL_WORKERS=1`, `AETHER_REQUEST_ID=0`, `AETHER_REQUEST_HEADERS=0`.

| Target | GET /ping req/s | POST /echo req/s |
|--------|----------------:|-----------------:|
| **Aether QBE** (`workers=1`) | **203 263** | **88 057** |
| Aether `--release` (`workers=1`) | 188 075 | 86 937 |
| NestJS Express | 64 792 | 51 062 |
| Gin | 189 441 | 177 275 |

vs **0.6.0** (same machine/flags): QBE ping **+28%** (159k→203k), echo **+14%** (77k→88k); `--release` ping **+270%** (51k→188k), echo **+94%** (45k→87k). Nest/Gin within noise.

Notes:

- QBE ping now **beats Gin** on this run (203k vs 189k). Echo is still ~2.0× behind Gin (88k vs 177k) — remaining G2 (JSON/string vs Gin’s single encoder).
- `--release` with process-env `NOX_POOL_WORKERS=1` is no longer 3× slower than QBE (ping 1.08×). The 0.6.0 `--release` collapse was the too-late `set_var` (CPU-sized M:N pool on a `workers=1` microbench).
- `wrk` socket read errors remain Aether-only (QBE ping 1632 / echo 691; `--release` ping 1508 / echo 680). Nest/Gin 0. See G4 in `docs/PERF_GAPS.md`.

### 0.6.0 (`wrk -t4 -c40 -d8s`, darwin arm64, Nox 1.29.0) — historical

Quiet re-run (previous 0.6.0 table was contaminated by a concurrent bench). Same flags as 0.4.1.

| Target | GET /ping req/s | POST /echo req/s |
|--------|----------------:|-----------------:|
| **Aether QBE** (`workers=1`) | **159 233** | **77 223** |
| Aether `--release` (`workers=1`) | 50 900 | 44 752 |
| NestJS Express | 65 564 | 50 512 |
| Gin | 191 404 | 180 104 |

Notes:

- QBE ping/echo matches the 0.4.1 band (ping ~160k, echo ~77k) and still beats Nest; Gin still leads both.
- LLVM `--release` M:N is **not** a free win on this single-worker JSON ping/echo path (pool overhead). It remains the supported production binary path on macOS/arm64 for shared-heap multicore, not the default bench winner.
- Aether rows showed `wrk` socket read errors (QBE ping 1271 / echo 599; `--release` ping 400 / echo 348); Nest/Gin did not.

### 0.4.1 cross-stack (`wrk -t4 -c40 -d8s`, darwin arm64) — historical, quieter machine

| Target | GET /ping req/s | POST /echo req/s |
|--------|----------------:|-----------------:|
| **Aether** (`workers=1`, prod CORS off) | **166 506** | **79 147** |
| NestJS Express | 64 905 | 51 538 |
| Gin | 185 836 | 179 314 |

Same machine micro-probe (`-d5s`): bare Nox ~231k; Aether CORS off ~163k; Aether `cors=*` ~158k.

vs **0.4.0** Aether ping ~90k / echo ~48k under the old always-on CORS header path (~**+85%** ping, **+65%** echo).

### 0.4.0 published (historical)

| Target | GET /ping req/s | POST /echo req/s |
|--------|----------------:|-----------------:|
| Aether (old CORS path) | ~90k | ~48k |
| NestJS Express | ~67k | ~52k |
| Gin | ~191k | ~181k |

## What the bench exposes about Nox / Aether

See `docs/NOX_LIMITATIONS.md` §§16–19, `docs/PERF.md`, and the gap report
[`docs/PERF_GAPS.md`](PERF_GAPS.md) (G1 ping / G2 echo / G3 `--release` / G4 sockets).
