# Nox sınırları — durum (noxc 2.9.0, 2026-12-11)

Aether **0.18.1** **Nox ≥ 2.9.0** ister. Yayımlanmış 0.17.4 **≥ 2.2.113** üzerinde kalır. Tarihsel kanıt `docs/NOX_LIMITATIONS.md` içindedir.

Doğrulama bu makinede `noxc 2.9.0` ile yapıldı: `noxc check` tip hatasında çıkış kodu 1; `app.build` değer olarak geçilebiliyor; `serve_multicore(port, app.make_handle, n)` başka dosyadan tip kontrolünden geçiyor; aynı çağrı bir fonksiyon parametresiyle `NotCallable` kalıyor.

---

## Kapanan ve Aether’e bağlanan

| Konu | Nox | Aether |
|---|---|---|
| Havuz boyutu süreç başında kilitliydi; ölü `serve_multicore` dalı havuzu CPU sayısına çekiyordu | 2.9.0: program 1 işçiyle başlar, `serve_multicore(num_threads)` havuzu büyütür. `nox.tasks.set_pool_workers` yalnız büyütür (en çok 64) | `require_pool_env` artık hata vermez; havuzu büyütür. `AETHER_WORKERS` > 64 boot’ta reddedilir |
| 413 gövdesi düz metindi | 2.9.0: `configure(too_large_body, too_large_content_type)` | Limit aşımı `{"error":{"code":"payload_too_large","message":"payload too large"}}`, `Content-Type: application/json` |
| Worker’lar arası sinyal yoktu | 2.9.0: `nox.atomic.Event` + `handler_config` | `AETHER_WORKERS>1` iken ebeveyn bir Event oluşturur, tutamağı `handler_config`’e yazar. `begin_shutdown` bunu kurar. Dosya bayrağı, operatörün elle dokunması için durur |
| Fabrika yalnız aynı dosyadaki çıplak isimdi; `module.fn` değer olarak import’u düşürüyordu | 2.9.0: import edilen fabrika (`app.make_handle`) ve `str` parametreli fabrika kabul edilir | `use_build` sarmalayıcısı kalktı. Dinleme döngüsü hâlâ uygulama paketinde: parametre olarak verilen fabrika reddediliyor |
| `create_dir_all` yalnız `/` bölüyordu | 2.8.1: `\` de tanınır | Yaşam döngüsü yolunda elle `\` → `/` dönüşümü kaldırıldı |
| Tek işçili `serve` / `serve_ws` `ip_family` okumuyordu | 2.8.2 | Tek işçili WebSocket + IPv6 boot hatası kaldırıldı. Tek işçili HTTP IPv6 yolu hâlâ `listen_v6` + `serve_fd` |
| HTTP/3 tek UDP soketi, `workers>1` yasaktı | 2.9.0: `serve_multicore_tls` her worker’da QUIC açar | `AETHER_WORKERS>1` ile HTTP/3 boot’u kabul edilir |
| `noxc check` tip hatasında 0 çıkıyordu | 2.9.0’da çıkış kodu 1 | Betikler çıkış koduna güvenebilir |
| `noxc publish` hep `main` arıyordu | 2.8.0: `nox.json` `repository`, `description`, `tags`, `license`, `version` ve `"publish": {"ref": "v{version}"}` | Kök `nox.json` bu alanları taşır. `noxc build` CLI’yi `build.nox` ile kurar |
| Derin özyineleme yığını taşırıyordu | 2.3.0: fiber yığını büyür; taşma tanılanır | DTO taraması iteratif kaldı; zorunlu bir geçiş değil |

## Kapanan, Aether’de bilinçli olarak kullanılmayan

| Konu | Neden duruyor |
|---|---|
| `nox.tasks.with_timeout` (2.8.2) | Kooperatif: görev `await` veya `checkpoint` etmezse iptal olmaz. `on_ready` senkron bir hook. Süre hâlâ hook döndükten sonra ölçülür |
| HTTP/3 `peer_addr` (OpenSSL ≥ 4) | CI ve bu sınıf OpenSSL 3.5/3.6 kullanır; orada adres boş kalır. `AETHER_RATE_LIMIT` ile HTTP/3 birlikte açılmaz |
| Giden `nox.http.request` / `Pool` | Çekirdekte HTTP istemcisi yok; ayrı paket olarak duruyor |
| Paylaşılan `dict` / `list` okuma bariyerleri | Metrik, kota ve WebSocket odası hâlâ worker’a özel. Event bir sayaç taşımaz |

## Açık kalan

1. **Paket içe aktaran modülün işlevi değer olamaz.** `app.nox` `aether` içe aktardığında `app.build` bir argüman olarak `UndefinedVariable` verir; `app.build(host)` çağrısı geçerlidir. İskelet bu yüzden yerel bir `build` sarmalayıcısı tutar. Paket içermeyen iki yerel dosyada `mod.fn` değer olarak durur.
2. **Fabrika parametre olamaz.** `serve_multicore` yalnız bu dosyadaki veya import edilen bir fonksiyon adını kabul eder. Dinleme matrisi `runtime.nox` / `hello_api` içinde kalır. İskelet `boot_factory` ile Event tutamacını işler. Tek işçili süreç dosya drain’ini kullanır.
3. **Event yoklamalıdır.** `wait` 1 ms’den 5 ms’ye çıkar. Çekirdek futex’i yok. Mesaj taşımaz. Süreçler arası sinyal `nox.sharedmem` ile ayrıdır.
4. **Hazır olma hook’u iptal edilmez.** Takılı bir DB çağrısı worker’ı tutar.
5. **Windows `ip_family` yok sayılır.**
6. **Tip yansıması / dekoratör handler.** `class_init_param_type` mangled ad döner. `decorator_handler` yalnız top-level fonksiyon içindir. `DtoSchema` elle yazılır.
7. **Yerel path bağımlılığı.** Nox 2.8.2 `requires[]` içinde `"path"` kabul eder ve çalışma ağacını doğrudan yükler. Aether’in kendi pini etiket olarak kalır; tüketicinin manifestine `"."` yazmak yanlış ağacı bağlardı. `scripts/smoke_package.sh` kirli ağacı önbelleğe `rsync` etmeye devam eder.
