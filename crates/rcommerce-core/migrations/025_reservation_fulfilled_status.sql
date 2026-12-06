-- Migration 025: add 'fulfilled' to reservation_status.
--
-- Fulfillment ends a committed reservation's claim on stock: the goods leave,
-- so reserved_quantity drops (available_quantity is unchanged — it was already
-- decremented at commit). The reservation transitions to 'fulfilled' rather
-- than staying 'committed', keeping the invariant
--   reserved_quantity == SUM(quantity) of COMMITTED reservations
-- true for shipped orders too.
--
-- ADD VALUE IF NOT EXISTS is safe on PostgreSQL 12+ (the project requires 13+,
-- see docs/development/developer-guide.md). It is a single statement run in
-- autocommit by the Migrator (raw_sql, no surrounding transaction), so it also
-- satisfies the pre-12 "ADD VALUE outside a transaction" rule.
ALTER TYPE reservation_status ADD VALUE IF NOT EXISTS 'fulfilled';

-- Migration 003 created status as VARCHAR with a CHECK listing the four old
-- values; migration 013 changed the column to the reservation_status enum but
-- left that CHECK behind, so it would reject the new 'fulfilled' value. The
-- enum itself now governs valid values, so the stale CHECK is redundant — drop
-- it. IF EXISTS keeps this idempotent on databases that never had the CHECK.
ALTER TABLE stock_reservations
    DROP CONSTRAINT IF EXISTS stock_reservations_status_check;