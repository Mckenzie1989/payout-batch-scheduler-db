--liquibase formatted sql

--changeset payouts:create-seller-accounts
--preconditions onFail:MARK_RAN
--precondition-sql-check expectedResult:0 SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = 'seller_accounts'
-- One row per seller: the state of the bank account their payouts go to.
--   ACTIVE = payouts are accepted.  CLOSED = the bank refuses every payout, with no retry.
-- In this demo it stands in for the bank's own records: SimulatedBankGateway looks here.
CREATE TABLE seller_accounts (
    seller_id       INT          NOT NULL,
    seller_name     VARCHAR(120) NOT NULL,
    bank_name       VARCHAR(80)  NOT NULL,
    account_last4   CHAR(4)      NOT NULL,
    account_status  VARCHAR(20)  NOT NULL DEFAULT 'ACTIVE',
    updated_at      DATETIME(6)  NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
    CONSTRAINT pk_seller_accounts PRIMARY KEY (seller_id),
    CONSTRAINT ck_seller_accounts_status CHECK (account_status IN ('ACTIVE', 'CLOSED')),
    INDEX idx_seller_accounts_status (account_status)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;
