# Specification Quality Checklist: Promoções e Cupons de Desconto

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-02
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs)
- [x] Focused on user value and business needs
- [x] Written for non-technical stakeholders
- [x] All mandatory sections completed

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain
- [x] Requirements are testable and unambiguous
- [x] Success criteria are measurable
- [x] Success criteria are technology-agnostic (no implementation details)
- [x] All acceptance scenarios are defined
- [x] Edge cases are identified
- [x] Scope is clearly bounded
- [x] Dependencies and assumptions identified

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria
- [x] User scenarios cover primary flows
- [x] Feature meets measurable outcomes defined in Success Criteria
- [x] No implementation details leak into specification

## Notes

- Escopo perguntado antes da escrita (2026-12-02): tela de promoções, campo de cupom e "Meus
  cupons"; promoções automáticas fora.
- Padrões adotados (ajustáveis): um cupom por pedido, desconto só nos produtos, total mínimo de
  R$ 1,00, 10 códigos inválidos por hora, boas-vindas de 10% por 30 dias.
- Specs adequadas: 001, 002, 004, 005, 006, 007, 009, 010, 016, 017 e 018; `CLAUDE.md`.
