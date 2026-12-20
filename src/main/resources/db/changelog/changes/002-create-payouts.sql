--liquibase formatted sql

--changeset payouts:create-payouts
--preconditions onFail:MARK_RAN
--precondition-sql-check expectedResult:0 SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = 'payouts'
-- The source of the work: money owed to marketplace sellers. Another system would create and
-- approve these rows; the batch only picks up APPROVED ones that are due.
--   APPROVED -> PROCESSING (in a batch) -> PAID / FAILED.  ON_HOLD is never picked up.
-- Bank account numbers are deliberately not stored here, only the last four digits.
CREATE TABLE payouts (
    payout_id         VARCHAR(40)   NOT NULL,
    settlement_ref    VARCHAR(40)   NOT NULL,
    seller_id         INT           NOT NULL,
    seller_name       VARCHAR(120)  NOT NULL,
    country           CHAR(2)       NOT NULL,
    order_count       INT           NOT NULL,
    gross_amount      DECIMAL(12,2) NOT NULL,
    platform_fee      DECIMAL(12,2) NOT NULL,
    refund_amount     DECIMAL(12,2) NOT NULL DEFAULT 0,
    net_amount        DECIMAL(12,2) NOT NULL,
    currency          CHAR(3)       NOT NULL,
    payment_method    VARCHAR(20)   NOT NULL,
    bank_name         VARCHAR(80)   NOT NULL,
    account_last4     CHAR(4)       NOT NULL,
    status            VARCHAR(20)   NOT NULL,
    due_date          DATE          NOT NULL,
    approved_by       VARCHAR(60),
    approved_at       DATETIME(6),
    paid_at           DATETIME(6),
    failure_reason    VARCHAR(1000),
    created_at        DATETIME(6)   NOT NULL,
    updated_at        DATETIME(6)   NOT NULL,
    CONSTRAINT pk_payouts PRIMARY KEY (payout_id),
    CONSTRAINT uk_payouts_settlement_ref UNIQUE (settlement_ref),
    INDEX idx_payouts_status_due (status, due_date),
    INDEX idx_payouts_seller (seller_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;
