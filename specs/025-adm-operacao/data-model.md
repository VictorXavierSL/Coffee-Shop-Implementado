# Data Model — 025 (migração `020_admin_operation.sql`)

| Mudança | Detalhe |
|---|---|
| `products.status` | `TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active','unavailable','archived'))`; `is_available` sincronizado (`status = 'active'`) |
| `product_sizes.cost` | `NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (cost >= 0)`; seed com custos de demonstração |
| `extras.cost` | idem |
| `categories.position` | ordem (se ainda não existir) |
| `coupon_categories (coupon_id, category_id)` | compatibilidade por tipo |
| `coupon_sizes (coupon_id, size_code)` | compatibilidade por tamanho (`S`,`M`,`L`) |
| `order_items.unit_cost`, `order_items.extras_cost` | custo do momento da compra (027) |
| `delivery_reviews.note`, `.decided_by`, `.decided_by_username` | decisão do ADM (nota até 250) |
| `settings` | sem mudança de chaves: `delivery_fee_base`, `delivery_fee_base_km`, `delivery_fee_per_km`, `delivery_fee_max`, `cancellation_fee_percent` |
