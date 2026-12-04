# Data model — 014-A (onda 2)

Migração: `server/migrations/004_address.sql` (depois da `003_legal.sql` da 021-A).

## `addresses` (um por conta, FR-012)

| Coluna | Tipo | Regra |
|---|---|---|
| `user_id` | `TEXT PK` → `users` `ON DELETE CASCADE` | um endereço por conta |
| `cep` | `TEXT NOT NULL` | `^\d{8}$` |
| `street` | `TEXT NOT NULL` | 2–120 (research R5) |
| `district` | `TEXT NOT NULL` | 2–80 |
| `block` | `TEXT NOT NULL` | 1–30 (quadra) |
| `lot` | `TEXT NOT NULL` | 1–10 (lote) |
| `complement` | `TEXT NULL` | 0–80 |
| `reference` | `TEXT NULL` | 0–120 |
| `city` / `state` | `TEXT NOT NULL` | fixos `Palmas` / `TO` (`CHECK`) |
| `latitude` / `longitude` | `DOUBLE PRECISION NULL` | preenchidos pela 014-B (pino) |
| `point_status` | `TEXT NOT NULL DEFAULT 'pending'` | `pending` ou `confirmed` (014-B confirma) |
| `cep_source` | `TEXT NOT NULL` | `viacep` ou `fallback` |
| `updated_at` | `TIMESTAMPTZ NOT NULL` | |

- As colunas `users.address_title` e `users.address_line` da onda 1 continuam (o pedido da onda 1
  as usa); passam a ser **derivadas** de `addresses` ao salvar (título "Casa", linha montada), até a
  007 trocar o pedido para ler `addresses` (onda 4).

## `cep_lookups` (cache, FR-010)

| Coluna | Tipo | Regra |
|---|---|---|
| `cep` | `TEXT PK` | `^\d{8}$` |
| `found` | `BOOLEAN NOT NULL` | |
| `street`, `district` | `TEXT NULL` | |
| `city`, `state` | `TEXT NULL` | |
| `fetched_at` | `TIMESTAMPTZ NOT NULL` | |
| `expires_at` | `TIMESTAMPTZ NOT NULL` | encontrado: +30 dias; não encontrado: +1 dia |

## Seed

| Conta | Endereço |
|---|---|
| Ana | Quadra 104 Norte, Plano Diretor Norte |
| Bia Google | Taquaralto |
| Caio Apple | Plano Diretor Sul |
| Davi Sem Endereço (`davi@coffee.dev` / `davi` / `123456`) | **nenhum** (testa o cadastro obrigatório) |

Davi entra também na tabela de aceites da 021-A (versão vigente).

## No app

- **`DeliveryAddress`** (`core`): os campos acima menos `user_id`, mais `formatted` (uma linha para mostrar). O `Address` da onda 1 (`title`, `line`) continua para o pedido e o `User.address`.
- **`CepResult`**: `street?`, `district?`, `city`, `state`, `source`.
- `User.hasAddress` (ausente = `true`, para não travar servidores antigos) e `User.deliveryAddress` (ausente = `null`).

---

# Parte B (014-B, onda 5)

- **Sem migração nova**: `addresses.latitude`, `longitude` e `point_status` existem desde a
  `004_address`. A `011_map` (008) traz `map_geocodes` e `map_routes`.
- Contrato ([contracts/address-1.4.0.md](contracts/address-1.4.0.md)):
  - `AddressRequest.point: MapPoint` (opcional).
  - `DeliveryAddress.point: MapPoint|null` (opcional na leitura, para respostas antigas).
  - `AddressLocation { point: MapPoint, found: boolean, source: MapSource, tileUrl, attribution }`.
  - `RoutePreview { destination: MapPoint, route: MapRoute, distanceMeters, deliveryFee: Money,
    source: MapSource }`.
- Regras: `point` fora de `PalmasArea` → `422 outside_service_area` ("Esse ponto fica fora de
  Palmas. Ajuste o pino."); sem trajeto → `422 no_route`. Com `point` válido o `PUT` grava
  `point_status = confirmed`; sem `point`, `pending` (como na 014-A).
