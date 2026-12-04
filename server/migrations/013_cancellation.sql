-- 017 (onda 5, contrato 1.4.0): políticas de cancelamento e reembolso como documento legal.
-- As colunas de cancelamento e reembolso vieram na 012 (016).

ALTER TABLE legal_documents DROP CONSTRAINT legal_documents_type_check;
ALTER TABLE legal_documents ADD CONSTRAINT legal_documents_type_check
  CHECK (type IN ('terms', 'privacy', 'credits', 'cancellation'));
