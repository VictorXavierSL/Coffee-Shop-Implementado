# Data Model — 027 (migração `022_admin_monitoring.sql`)

| Mudança | Detalhe |
|---|---|
| `orders.address_district` | `TEXT NULL`; gravado na criação; preenchido para os antigos quando possível |
| `district_centers` | `district TEXT PK`, `lat`, `lng`, `source` (`seed` ou `geocode`), `updated_at` |
| `error_events` | `code TEXT`, `status INT`, `created_at`; índice por data; apagados após 24 h |
| `health_samples` | `service TEXT`, `state TEXT CHECK (state IN ('ok','slow','fallback','down'))`, `latency_ms INT`, `created_at`; apagados após 24 h |
