# Aether

[English](README.md) · [Türkçe](README.tr.md)

**[Nox](https://github.com/mburakmmm/nox-lang) için NestJS esintili API / backend framework’ü.**  
Pythonic modüller, closure tabanlı DI, guard / pipe / interceptor, typed DTO, OpenAPI + Swagger UI, WebSocket gateway ve SQLite iş kuyrukları.

**Sürüm:** 0.18.1 · **Lisans:** MIT · **Nox ≥ 2.9.0**  
Paket: `aether` · Repo: [github.com/mburakmmm/aether](https://github.com/mburakmmm/aether)

> [Nyx](https://github.com/mburakmmm/nyx)’ten bağımsızdır (Rails tarzı full-stack). HTTP API için **Aether**; HTML monolit için **Nyx**.

---

## Kurulum (Nox paketi)

Uygulama `nox.json`:

```json
{
  "name": "myapi",
  "entry": "main.nox",
  "requires": [
    {
      "alias": "aether",
      "repo": "github.com/mburakmmm/aether",
      "ref": "v0.18.1"
    }
  ]
}
```

```sh
noxc fetch
AETHER_ENV=development AETHER_WORKERS=1 NOX_POOL_WORKERS=1 noxc run main.nox
```

### Yerel path (geliştirme)

```json
{ "alias": "aether", "repo": "/absolute/path/to/aether", "ref": "master" }
```

### CLI iskelet

```sh
noxc install github.com/mburakmmm/aether@v0.18.1
aether new myapi
cd myapi && noxc fetch && chmod +x run.sh && ./run.sh
```

---

## 0.18.1

`aether new` Nox 2.9’da tip denetiminden geçer. Dinleme döngüsü `app.build` işlevini çağırır; onu değer olarak geçirmez.

## 0.18.0

Nox tabanı **2.9.0**. `AETHER_WORKERS` havuzu büyütür (en çok 64). Süreç içi drain `nox.atomic.Event` kullanır; stopping dosyası operatör dokunuşu için durur. `aether new` bu tutamacı işler. Limit üstü gövde JSON 413 döner. HTTP/3 birden fazla işçiyle açılabilir. `peer_addr` dolmadan (OpenSSL ≥ 4) HTTP/3 ile hız sınırı birlikte açılmaz. `nox.json` yayını `v{version}` kullanır. `noxc build` CLI’yi `build.nox` ile kurar.

## 0.17.4

Trace ve parent kimlikleri rastgele bayt. Büyük harfli `traceparent` yeni iz başlatır. OpenAPI güvenliği `AETHER_OPENAPI_BEARER` veya `RouteOptions.security` ile bildirilir; guard şema seçmez. DTO adı `Error` ayrılmıştır. Exception fırlatan veya `AETHER_READY_TIMEOUT_MS` sonrasında dönen `on_ready` hook’u 503 verir.

## 0.17.3

`GET /ready` hazır olma yoklaması. `AETHER_TRACE=1` W3C `traceparent` sürdürür. OpenAPI hata yanıtları ortak `Error` şemasını kullanır; korumalı işlemler `bearerAuth` ister. Drain yoklaması varsayılanı 25 ms. `aether new` rotaları `app.nox`, dinleme döngüsünü `runtime.nox` içine ayırır.

## 0.17.2

Kısmi TLS boot hatası, sıkı `/metrics` politikası, LB health sözleşmesi, RateStore kısa yol, HTTPS smoke ve Windows CI.

## 0.17.1

`/health` ve `/metrics` system-route politikası, public rate-limit argüman doğrulaması, TLS scaffold dalları ve genişletilmiş `API_1.0.md` yüzeyi.

## 0.17.0

Nox tabanı **2.2.113**. macOS ve Windows’ta `serve_multicore*` tek dinleme soketini paylaşır (Nox 2.1.195); accept artık tek SO_REUSEPORT işçisine kilitlenmez. `AETHER_HOST` IPv4 veya IPv6 literal olabilir; `nox.http.configure(bind_address=...)` ile bağlanır.

## 0.16.0

Nox tabanı **2.1.186** idi. Limiter açıkken `AETHER_RATE_LIMIT_MAX`, `AETHER_RATE_LIMIT_WINDOW_MS` ve `AETHER_RATE_LIMIT_MAX_BUCKETS` sıfırdan büyük olmalıdır. Bilinen istemci indeksten bulunur. Kova listesi yalnız yeni anahtar sığmadığında taranır. Kapasite varsayılanı 10000’dir. Release işi, kurulu `aether new` uygulamasını fetch, check ve HTTP isteğiyle doğrular.

## 0.15.0

Nox tabanı **2.1.186**. `X-Forwarded-For` güveni istek başlıklarını ister. Başlıksız tutamaç bütün istemcileri vekilin adresinde toplayamaz. Kota anahtarı kanonik IP’dir: `2001:0db8::1` ile `2001:db8::1` aynı kovadır, `::ffff:203.0.113.9` `203.0.113.9` olur. IP olmayan hop atlanır. Dolu depo yeni anahtarı reddeder, duran sayacı silmez. 404, 405 ve CORS preflight kotayı tüketmez. 401 ve 422 tüketir.

## 0.14.0

Nox tabanı **2.1.186**. Güvenilir vekilin arkasında istemci, listede olmayan en sağdaki `X-Forwarded-For` hop’udur. `AETHER_TRUSTED_PROXIES` adres ya da CIDR tutar. Hız sınırı guard ve pipe’dan önce çalışır. `handle_bare` başlıkları atlar, soket peer’ını geçirir. `aether new` bu sürümü ister.

## 0.13.0

Nox tabanı **2.1.186**. `aether new` bu sürümü ister. `X-Forwarded-For` yalnız `AETHER_TRUSTED_PROXIES` listesindeki peer’den okunur. Kimliği boş bir istek, hız sınırı açıkken 429 döner. HTTP/3 ile hız sınırı birlikte açılmaz.

## 0.12.0

Nox tabanı **2.1.186**. Aynı yolda `PATCH` başka bir methodu çalıştırmaz. `AETHER_HOST` boş ya da `0.0.0.0` olmalıdır. OpenAPI `boolean` ve `patch` yazar. Her istek TaskLocal durumunu temizler. `aether new` ve `aether version` paket kökünün dışında çalışır. Drain, sıkıştırılmış gövdeyi açmadan 503 döner. Bir WebSocket odasına ikinci katılım odada kalır. Hosted QBE, program `spawn` ya da `serve_multicore` kullanıyorsa LLVM ile aynı M:N havuzunu kullanır. `NOX_POOL_WORKERS` iki backend’de de süreç başında okunur.

## 0.11.0

Nox tabanı **2.1.186**. `AETHER_HTTP3=1` TLS’in yanında QUIC açar (`AETHER_WORKERS=1`, WebSocket kapalı). `AETHER_JSON=yyjson` için serve girişinde `import aether.engine_yyjson` gerekir; skaler gövde bu yoldan okunur. `AETHER_BODY_CODECS=br,zstd,lz4` eşleşen `aether.engine_*` importunu ister. Çekirdek bu C kütüphanelerini bağalmaz. DTO kalıpları `nox.regex` üzerinde kalır.

## 0.10.1

Nox tabanı **2.1.52**. JWT bearer token `nox.web.bearer_token` ile okunur; kenar boşluğu kırpılır. Başlık araması `nox.web.header` kullanır. `peer_host` aynıdır.

## 0.10.0

Nox tabanı **2.1.52**. Bu sürüm etiketlenene kadar yerelde durur. `AETHER_WORKERS>1` girişleri `serve_multicore*` çağrısına `make_handle` verir; her worker accept’ten önce kendi `Application` örneğini kurar. `AETHER_IPV6=1` ve `AETHER_WORKERS>1` birlikte `nox.http.configure` `ip_family` değerini kullanır (`1` dual-stack, `AETHER_IPV6_ONLY` ile `2`). Tek worker yine `listen_v6` + `serve_fd` kullanır. İstek kimliği ve `boot_id` UUID v7’dir. Hız sınırı penceresi ve istek günlüğü süresi monotonik saattir. Kuyruk lease’i duvar saatinde ve UUID v4’te kalır.

## 0.9.0

Nox tabanı **2.0.186**. `boot_for_serve`, `nox.http.configure` ve `set_http2` uygular. Tam `handle` `req.conn` geçirir; handler `ctx.sse()` / `ctx.stream()` ile o bağlantıya yazar. `with_cookie` / `expire_cookie` her çerez için ayrı `Set-Cookie` üretir. Production yanıtlarına, handler kendi değerini yazmadıysa, `nosniff`, `DENY` ve `no-referrer` eklenir. `POST /__aether/shutdown` dinlemeyi sürdürür ve 503 döner. `request_shutdown` drain dosyasını yazıp accept’i durdurur. SIGTERM dosyayı yazmadan accept’i durdurur; `finalize_serve` dosyayı `serve*` dönünce yazar. Benchmark HTTP/1.1’de kalır (`AETHER_HTTP2=0`).

Soket gövdesi `AETHER_MAX_BODY_BYTES` (varsayılan 1 MiB) üstündeyse Nox düz metin 413 döner ve handler çalışmaz. `0` Nox’un 10 MiB varsayılanını bırakır.

## 0.8.2

Nox tabanı **2.0.63**. `uri` alanı `nox.url.parse` ile bakılır (`http`/`https`, host zorunlu, IPv6 literal geçer). Sorgu sayıları kenar boşluğunu kabul eder. Metin şemaları `pattern`, `min_length` ve `max_length` kabul eder (`nox.regex`). Yapılandırılmış günlükler gizli alanları maskeler. `serve` imzaları aynıdır.

## 0.8.1

Nox tabanı **2.0.7**. 2.0.1’den beri standart kütüphane hataları İngilizce. Tek alanlı gövde kontrolü `nox.validate` ile aynı cümleleri basar; skaler ve iç içe şema aynı 422 ayrıntısını verir.

## 0.8.0

Nox tabanı **2.0.0**. LLVM varsayılan backend. `AETHER_WORKERS>1` hem LLVM hem QBE’de `serve_multicore` çağırır. LLVM havuzu süreç başında sabitlendiği için `NOX_POOL_WORKERS`, `AETHER_WORKERS` ile aynı olmalıdır; değilse süreç dinlemeye başlamaz.

## 0.7.2

Nox tabanı **1.171.2**. `nox.json` eski adları kalktı. Aether `parse`, `dump` ve `dump_string` kullanır.

## 0.7.1

Nox tabanı **1.142.24**. `AETHER_IPV6=1` tek worker ile `listen_v6` + `serve_fd`. `serve_multicore` IPv4 kalır. `client_ip()` `peer_addr` içinden portu ayırır.

## 0.7.0

Nox tabanı **1.142.2**. JWT ve base64 `nox.jwt` / `nox.base64` üzerinden. Sorgu şemaları number ve bool kabul eder. Hata JSON’unda `line` vardır. Bağlı metod handler olur: `m.get("/ping", ctl.show)`.

`HttpRequest` beşinci alan `peer_addr`. Drain kontrolü her istekte dosyaya bakmaz; worker başına `AETHER_STOP_POLL_MS` (varsayılan 25) önbellek. Ayrıntı `docs/SCOPE.md` ve `docs/NOX_LIMITATIONS.md`.

## 0.6.5

`boot_for_serve` / `finalize_serve`; multicore’da idle parent Application yok.
Koordineli graceful drain (`aether.lifecycle`, 503 + slot-local hooks,
opsiyonel `POST /__aether/shutdown`). `docs/SCOPE.md`.

## 0.6.4

Worker-local Application scope (`docs/SCOPE.md`). Idempotent `build()`,
worker metrics/rate-limit, route-shape collision, `route_key` normalize fix.

## 0.6.3

Nox ≥ 1.29.8. `workers>1` → `serve_multicore`. `AETHER_LLVM` kaldırıldı.
1.29.8 decode arena + Aether G2/A1–A7. Echo ≈ Gin.

## 0.6.2

Nox ≥ 1.29.4. `--release` tek `serve()` (`AETHER_LLVM=1`); QBE `workers>1`
`serve_multicore` (SO_REUSEPORT). 0.6.3 / Nox 1.29.5 ile geçersiz.

## 0.6.1

Nox ≥ 1.29.3. `NOX_POOL_WORKERS` exec’ten önce (`./run.sh`). Tek JSON decode.
`dispatch_from_parts` / `handle_bare`. `AETHER_REQUEST_ID=0`.

## 0.6.0

Nox ≥ 1.29.0 çift runtime: QBE shared-nothing; `noxc build --release` M:N havuz
(macOS/arm64).

## 0.5.0

Desteklenen multicore: `dispatch_ensure` ile worker başına AppBind boot. Varsayılan workers=1.

## 0.4.4

DTO fingerprint (sıra bağımsız + nested), reclaim batch, contention test, route normalize, tag remote smoke.

## 0.4.3

Atomik stale reclaim, framework route / DTO isim çakışması boot kontrolü, release ref + package smoke.

## 0.4.2

Production correctness: workers=1 default, queue lease affected-row, metrics pattern key,
RateStore instance, body cache, string-only query/header, constant-time auth.

## 0.4.1

Hot-path: production CORS opt-in, tek header kopyası, lazy query, route metrics opt-in.

## 0.4.0

Query/header DTO + OpenAPI params, HS256 JWT (`jwt_bearer`), kuyruk lease dokümanı,
Aether / NestJS / Gin / Axum benchmark (`docs/BENCHMARKS.md`).

## 0.3.0

Correctness hardening: her response’ta `X-Request-Id`/CORS, interceptor unwind,
TaskLocal request bag, güvenli rate-limit varsayılanı, CORS allowlist, per-app
metrics, queue lease token + reclaim→DLQ.

## 0.2.0’da yeni

- Path prefix, `import_module`, exception filter
- CORS, body limiti, rate limit, 405, trailing slash
- OpenAPI `$ref` + status, `/docs` Swagger UI
- DTO format (`email` / `uuid` / `uri`) ve sayı aralığı
- `X-Forwarded-For` → `client_ip` (opt-in)
- Kuyruk stale reclaim + DLQ
- WebSocket oda / broadcast + token auth
- `/metrics`

Dogfood: `examples/hello_api` ve kardeş referans uygulama [`aether-demo`](https://github.com/mburakmmm/aether-demo) (Postgres + JWT + OpenAPI + health/drain).

Detaylı İngilizce README: [README.md](README.md) · mimari: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) · operasyon: [docs/OPERATIONS.md](docs/OPERATIONS.md) · 1.0 yüzeyi: [docs/API_1.0.md](docs/API_1.0.md) · semver: [docs/SEMVER.md](docs/SEMVER.md) · Nox limitleri: [docs/NOX_LIMITATIONS.md](docs/NOX_LIMITATIONS.md) · kuyruk: [docs/QUEUE.md](docs/QUEUE.md) · benchmark: [docs/BENCHMARKS.md](docs/BENCHMARKS.md).

## Lisans

MIT
