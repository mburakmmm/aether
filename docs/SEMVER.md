# Semver and breaking-change policy

Aether follows **semver** for the tagged package (`vMAJOR.MINOR.PATCH`).

## What counts as breaking (MAJOR)

- Removing or renaming a symbol listed in [`API_1.0.md`](API_1.0.md)
- Changing the meaning of a stable `AETHER_*` env var in a way that fails previously valid production configs
- Changing default security posture in a silent way (e.g. trusting XFF without proxies)
- Changing JSON error envelope fields (`error.code` / `error.message`) for successful boot paths

## What is MINOR

- New modules or symbols
- New optional env vars with safe defaults
- New routes mounted only when an opt-in flag is on
- Performance improvements that preserve observed API behavior

## What is PATCH

- Bug fixes that restore documented behavior
- Doc-only changes
- Test / CI hardening

## Migration note template

When a MINOR or MAJOR ships a behavior change, add a `CHANGELOG.md` subsection:

```markdown
### Migration

- Before: …
- After: …
- Action: set `AETHER_…=…` / change import `aether.x` → `aether.y`
```

## Pin matrix

| Aether | Requires Nox | Notes |
|--------|--------------|-------|
| 0.17.0–0.17.4 | ≥ 2.2.113 | Shared listen on macOS/Windows (Nox 2.1.195+); `AETHER_HOST` bind literals |
| 0.18.x | ≥ 2.9.0 | Drain `Event`, pool grow, JSON 413, HTTP/3 on `serve_multicore_tls`, `build.nox` |
| 1.0.0 (candidate) | ≥ 2.9.0 (or floor on tag day) | Freeze surface in `API_1.0.md` |

Consumers should pin Aether with an exact tag (`v0.17.0`) and keep Nox at or above the floor in CI.
