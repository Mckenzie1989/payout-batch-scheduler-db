--liquibase formatted sql

--changeset payouts:create-batch-status
--preconditions onFail:MARK_RAN
--precondition-sql-check expectedResult:0 SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = 'batch_status'
-- Batch header: one row per batch run (status IN_PROGRESS -> SUCCESS / FAILED).
-- batch_id is region-type-date-time, e.g. NA-SOD-20261221-0900. Recovery can set an
-- interrupted batch back to IN_PROGRESS.
CREATE TABLE batch_status (
    batch_id     VARCHAR(100) NOT NULL,
    region       VARCHAR(20),
    batch_type   VARCHAR(20),
    runtime      TIME,
    status       VARCHAR(20),
    total_items  INT          NOT NULL DEFAULT 0,
    start_time   DATETIME(6),
    end_time     DATETIME(6),
    CONSTRAINT pk_batch_status PRIMARY KEY (batch_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

--changeset payouts:create-batch-detail
--preconditions onFail:MARK_RAN
--precondition-sql-check expectedResult:0 SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = 'batch_detail'
-- Batch detail: one row per account in a batch (status PENDING -> SUCCESS / FAILED),
-- worked out from that account's rows in batch_payment.
-- execution_batch_id ties the row to the MQ chunk that carried that account.
CREATE TABLE batch_detail (
    id                  BIGINT       NOT NULL AUTO_INCREMENT,
    batch_id            VARCHAR(100) NOT NULL,
    execution_batch_id  VARCHAR(120),
    account_number      INT,
    status              VARCHAR(20),
    error_message       VARCHAR(1000),
    updated_time        DATETIME(6),
    CONSTRAINT pk_batch_detail PRIMARY KEY (id),
    INDEX idx_batch_detail_batch_status (batch_id, status),
    INDEX idx_batch_detail_batch_account (batch_id, account_number),
    INDEX idx_batch_detail_execution (execution_batch_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

--changeset payouts:create-batch-lock
--preconditions onFail:MARK_RAN
--precondition-sql-check expectedResult:0 SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = 'batch_lock'
-- Distributed lock: one row per batch, with lock_key = batch_id. The unique key lets only one
-- server create it. Keep these rows: a COMPLETED row is what stops a slot running again.
--   LOCKED    = being published; treated as crashed if not updated for recovery.stale-after
--   COMPLETED = published; only recovery may reopen it, if payments are still unfinished
--   RELEASED  = publishing failed, may be tried again
CREATE TABLE batch_lock (
    id            BIGINT       NOT NULL AUTO_INCREMENT,
    lock_key      VARCHAR(150) NOT NULL,
    status        VARCHAR(20),
    created_time  DATETIME(6),
    updated_time  DATETIME(6),
    CONSTRAINT pk_batch_lock PRIMARY KEY (id),
    CONSTRAINT uk_batch_lock_key UNIQUE (lock_key)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

--changeset payouts:create-batch-payment
--preconditions onFail:MARK_RAN
--precondition-sql-check expectedResult:0 SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = 'batch_payment'
-- One row per payment (status PENDING -> SUCCESS / FAILED). The primary key stops a payment
-- from entering two batches; retries and crash recovery only pick up PENDING rows.
CREATE TABLE batch_payment (
    payment_id      VARCHAR(100)  NOT NULL,
    batch_id        VARCHAR(100)  NOT NULL,
    account_number  INT,
    amount          DECIMAL(19,4),
    currency        VARCHAR(3),
    beneficiary     VARCHAR(255),
    status          VARCHAR(20),
    error_message   VARCHAR(1000),
    updated_time    DATETIME(6),
    CONSTRAINT pk_batch_payment PRIMARY KEY (payment_id),
    INDEX idx_batch_payment_batch_status (batch_id, status),
    INDEX idx_batch_payment_batch_account (batch_id, account_number),
    INDEX idx_batch_payment_status (status)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;
