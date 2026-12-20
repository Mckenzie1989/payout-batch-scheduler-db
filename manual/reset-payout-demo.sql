-- Run by hand (Liquibase does not run it) to watch the demo again from the start.
-- Wait until no batch is IN_PROGRESS first. It DELETES the history of every batch that holds
-- payouts, then makes those payouts payable again. Never use it on real data.
USE payout_batch;
CREATE TEMPORARY TABLE demo_batches AS
    SELECT DISTINCT bp.batch_id FROM batch_payment bp JOIN payouts p ON p.payout_id = bp.payment_id;
DELETE FROM batch_lock    WHERE lock_key IN (SELECT batch_id FROM demo_batches);
DELETE FROM batch_detail  WHERE batch_id IN (SELECT batch_id FROM demo_batches);
DELETE FROM batch_status  WHERE batch_id IN (SELECT batch_id FROM demo_batches);
DELETE FROM batch_payment WHERE batch_id IN (SELECT batch_id FROM demo_batches);
DROP TEMPORARY TABLE demo_batches;
UPDATE payouts SET status = 'APPROVED', paid_at = NULL, failure_reason = NULL, updated_at = NOW(6)
WHERE status IN ('PROCESSING', 'PAID', 'FAILED');
