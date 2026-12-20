--liquibase formatted sql

-- Demo data only: both changesets have the "demo" context. All names are made up. CRC32 gives
-- repeatable "random" values, so every machine gets the same data (dates are relative to today).

-- 20,000 payouts for 2,500 sellers. About 95% are APPROVED and due now, the rest ON_HOLD or due
-- next week. Skipped if payouts already has rows.
--changeset payouts:demo-payouts context:demo
--preconditions onFail:MARK_RAN
--precondition-sql-check expectedResult:0 SELECT COUNT(*) FROM payouts
INSERT INTO payouts (payout_id, settlement_ref, seller_id, seller_name, country, order_count, gross_amount,
                     platform_fee, refund_amount, net_amount, currency, payment_method, bank_name, account_last4,
                     status, due_date, approved_by, approved_at, created_at, updated_at)
SELECT CONCAT('PO-', LPAD(a.n, 8, '0')),
       CONCAT('STL-', a.country, '-', LPAD(a.s, 4, '0'), '-', LPAD(a.n, 6, '0')),
       1001 + a.s,
       CONCAT(ELT(1 + a.s MOD 25, 'Amber', 'Birch', 'Blue', 'Bright', 'Cedar', 'Clover', 'Copper', 'Coral', 'Crescent',
                  'Elm', 'Golden', 'Granite', 'Harbour', 'Indigo', 'Juniper', 'Lunar', 'Maple', 'Meadow', 'Northern',
                  'Olive', 'Pebble', 'River', 'Silver', 'Summit', 'Willow'), ' ',
              ELT(1 + (a.s DIV 25) MOD 25, 'Audio', 'Bakery', 'Bicycles', 'Books', 'Camping', 'Candles', 'Ceramics',
                  'Coffee', 'Cookware', 'Crafts', 'Electronics', 'Fitness', 'Footwear', 'Furniture', 'Garden', 'Home',
                  'Jewellery', 'Kids', 'Lighting', 'Outdoors', 'Pets', 'Stationery', 'Textiles', 'Tools', 'Toys'), ' ',
              ELT(1 + a.s DIV 625, 'Co', 'Trading', 'Supply', 'Studio')),
       a.country,
       a.orders,
       a.gross,
       ROUND(a.gross * 0.12, 2),
       a.refund,
       a.gross - ROUND(a.gross * 0.12, 2) - a.refund,
       ELT(FIELD(a.country, 'US', 'GB', 'DE', 'FR', 'CA'), 'USD', 'GBP', 'EUR', 'EUR', 'CAD'),
       ELT(FIELD(a.country, 'US', 'GB', 'DE', 'FR', 'CA'), 'ACH', 'FASTER_PAYMENTS', 'SEPA', 'SEPA', 'EFT'),
       ELT(1 + CRC32(CONCAT('bank', a.s)) MOD 6, 'First Example Bank', 'Sample Savings', 'Demo National Bank',
           'Test Valley Credit Union', 'Placeholder Trust', 'Mock Street Bank'),
       LPAD(CRC32(CONCAT('acct', a.s)) MOD 10000, 4, '0'),
       IF(a.r < 3, 'ON_HOLD', 'APPROVED'),
       IF(a.r IN (3, 4), CURRENT_DATE + INTERVAL 7 DAY, CURRENT_DATE - INTERVAL CRC32(CONCAT('due', a.n)) MOD 3 DAY),
       IF(a.r < 3, NULL, ELT(1 + a.n MOD 3, 'finance.team', 'payouts.lead', 'auto-approval')),
       IF(a.r < 3, NULL, NOW(6) - INTERVAL (60 + CRC32(CONCAT('appr', a.n)) MOD 2000) MINUTE),
       NOW(6) - INTERVAL (3000 + CRC32(CONCAT('made', a.n)) MOD 5000) MINUTE,
       NOW(6)
FROM (SELECT b.*,
             ELT(1 + CRC32(CONCAT('ctry', b.s)) MOD 10, 'US', 'US', 'US', 'US', 'GB', 'GB', 'DE', 'DE', 'FR', 'CA') AS country,
             ROUND(b.orders * (14 + CRC32(CONCAT('avg', b.n)) MOD 9000 / 100), 2) AS gross,
             IF(CRC32(CONCAT('ref', b.n)) MOD 5 = 0, ROUND(b.orders * (CRC32(CONCAT('refa', b.n)) MOD 300 / 100), 2), 0.00) AS refund
      FROM (SELECT d.n,
                   FLOOR(2500 * POW(CRC32(CONCAT('seller', d.n)) / 4294967296, 1.5)) AS s,
                   1 + CRC32(CONCAT('ord', d.n)) MOD 40 AS orders,
                   CRC32(CONCAT('status', d.n)) MOD 100 AS r
            FROM (SELECT 1 + d1.i + 10 * d2.i + 100 * d3.i + 1000 * d4.i + 10000 * d5.i AS n
                  FROM (SELECT 0 AS i UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
                        UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d1
                  CROSS JOIN (SELECT 0 AS i UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
                        UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d2
                  CROSS JOIN (SELECT 0 AS i UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
                        UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d3
                  CROSS JOIN (SELECT 0 AS i UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
                        UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d4
                  CROSS JOIN (SELECT 0 AS i UNION ALL SELECT 1) d5) d) b) a;

-- One account for each seller in payouts, about 1 in 200 of them CLOSED.
--changeset payouts:demo-seller-accounts context:demo
INSERT INTO seller_accounts (seller_id, seller_name, bank_name, account_last4, account_status)
SELECT p.seller_id, MIN(p.seller_name), MIN(p.bank_name), MIN(p.account_last4),
       IF(CRC32(CONCAT('closed', p.seller_id)) MOD 200 = 0, 'CLOSED', 'ACTIVE')
FROM payouts p
LEFT JOIN seller_accounts a ON a.seller_id = p.seller_id
WHERE a.seller_id IS NULL
GROUP BY p.seller_id;
