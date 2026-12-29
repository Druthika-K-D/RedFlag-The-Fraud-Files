-- ============================================================
-- RedFlag - Fraud Detection Submission
-- Student: Druthika K D | Batch: DA-DS-1
-- ============================================================

USE redflag;

-- =================================================================
-- PATTERN 1:VELOCITY FRAUD
-- What I'm looking for:Users with 30+ transactions in a single day.
-- Expected suspects: Approximately 50
-- =================================================================
SELECT
    user_id,DATE(txn_time)as attack_date,
    COUNT(*)as daily_txn_count
FROM transactions
GROUP BY
    user_id,
    DATE(txn_time)
HAVING COUNT(*)>=30
ORDER BY
    daily_txn_count desc;

-- My findings:
-- 50 were returned meaning 50 suspect user-days were flagged.
-- Top 3 users by transaction count:
-- user 14569(60 transactions on 2024-04-03),user 14556(60 transactions on 2024-05-28),user 14564(59 transactions on 2024-02-15).


-- ======================================================================================
-- PATTERN 2:ROUND-AMOUNT CLUSTERING
-- What I'm looking for:Users with 15 or more transactions using specified round amounts.
-- Expected suspects:Exactly 25
-- ======================================================================================
SELECT
    user_id,
    COUNT(*)as total_round_transactions
FROM transactions
WHERE amount in(100,200,500,1000,2000,5000,10000)
GROUP BY
    user_id
HAVING count(*)>=15
ORDER BY
    total_round_transactions desc;

-- My findings:
-- 25 suspect users were flagged for round-amount clustering.
-- Top 3 users:user 14533-30 round transactions,user 14534-30round transactions,user 14535-30 round transactions.


-- ============================================================================
-- PATTERN 3:CARD TESTING
-- What I'm looking for:Users making 30+ transactions below 10 in a single day.
-- Expected suspects:Exactly 20
-- ============================================================================
SELECT
    user_id,
    DATE(txn_time)as transaction_date,
    COUNT(*)as total_small_transactions
FROM transactions
WHERE amount<10
GROUP BY
    user_id,
    DATE(txn_time)
HAVING count(*)>=30
ORDER BY
    total_small_transactions desc;

-- My findings:
-- 20 suspect user-days were flagged for card testing.
-- Top 3 results:user 14569(60 transactions on 2024-04-03),user 14556(60 transactions on 2024-05-28),user 14564(59 transactions on 2024-02-15).


-- ============================================================
-- PATTERN 4:FAILED PAYMENT ABUSE
-- What I'm looking for:Users with 20+ failed transactions.
-- Expected suspects:Exactly 25
-- ============================================================
SELECT
    user_id,
    COUNT(*)as total_failed_transactions
FROM transactions
WHERE status='FAILED'
GROUP BY
    user_id
HAVING COUNT(*)>=20
ORDER BY
    total_failed_transactions desc;

-- My findings:
-- 25 suspect users were flagged for failed payment abuse.
-- Top 3 users:user 14595(35 failed transactions),user 14593(34 failed transactions),user 14576(33 failed transactions).


-- =========================================================================================
-- PATTERN 5:ODD-HOUR TRANSACTIONS
-- What I'm looking for:Users making at least 80% of their transactions between 2AM and 4AM.
-- Expected suspects:Exactly 20
-- =========================================================================================
SELECT
    user_id,
    COUNT(*)as total_transactions,
    SUM(HOUR(txn_time)BETWEEN 2 and 4)as odd_hour_transactions
FROM transactions
GROUP BY
    user_id
HAVING COUNT(*)>=30
    AND SUM(HOUR(txn_time)BETWEEN 2 and 4)/COUNT(*)>=0.80
ORDER BY
    odd_hour_transactions desc;

-- My findings:
-- 20 suspect users were flagged for odd-hour transactions.
-- Top 3 users:user 14608(58 odd-hour transactions out of 63),user 14606(49 odd-hour transactions out of 52),user 14607(46 odd-hour transactions out of 53).


-- ============================================================
-- PATTERN 6:MONEY MULE ACTIVITY
-- What I'm looking for:Users with 8+ CREDIT transactions.
-- Expected suspects:Exactly 30
-- ============================================================
SELECT
    user_id,
    COUNT(*)as total_credit_transactions
FROM transactions
WHERE txn_type='CREDIT'
GROUP BY
    user_id
HAVING COUNT(*)>=8
ORDER BY
    total_credit_transactions desc;

-- My findings:
-- 30 suspect users were flagged for money mule activity.
-- Top 3 users:user 14630(15 credit transactions),user 14637(15 credit transactions),user 14640(15 credit transactions).


-- ============================================================
-- PATTERN 7:REFUND ABUSE
-- What I'm looking for:Users with more than 40% of transactions being REFUND transactions.
-- Expected suspects:Approximately 24–25
-- ============================================================
SELECT
    user_id,
    COUNT(*)as total_transactions,
    SUM(CASE WHEN txn_type='REFUND'THEN 1 ELSE 0 END)as total_refunds
FROM transactions
GROUP BY
    user_id
HAVING count(*)>=20
    AND SUM(CASE WHEN txn_type='REFUND' THEN 1 ELSE 0 END)/COUNT(*)>0.40
ORDER BY
    total_refunds desc;

-- My findings:
-- 24 suspect users were flagged for refund abuse.
-- Top 3 users:user 14657(36 refunds out of 60 transactions),user 14659(34 refunds out of 60 transactions),user 14656(33 refunds out of 57 transactions).


-- =========================================================================================================
-- PATTERN 8:MERCHANT COLLUSION
-- What I'm looking for:Merchants where the top 5 users contribute more than 60% of total transaction value.
-- Expected suspects:Exactly 15 merchants
-- =========================================================================================================
WITH user_merchant_totals as(
    SELECT
        merchant_id,user_id,
        SUM(amount)as user_total_value
    FROM transactions
    GROUP BY
        merchant_id,user_id
),
ranked_users as(
    SELECT
        merchant_id,user_id,
        user_total_value,
        ROW_NUMBER() OVER(
            PARTITION BY merchant_id
            ORDER BY user_total_value desc
        )as user_rank
    FROM user_merchant_totals
),
merchant_concentration as(
    SELECT
        merchant_id,
        SUM(user_total_value)as total_merchant_value,
        SUM(
            CASE
                WHEN user_rank<=5 THEN user_total_value
                ELSE 0
            END
        )as top_5_user_value
    FROM ranked_users
    GROUP BY merchant_id
)
SELECT
    merchant_id,total_merchant_value,top_5_user_value,
    ROUND(top_5_user_value/total_merchant_value,2)
        as concentration_ratio
FROM merchant_concentration
WHERE top_5_user_value/total_merchant_value>0.60
ORDER BY
    concentration_ratio desc;

-- My findings:
-- 15 merchants were flagged for possible merchant collusion.
-- Top 3 merchants:Merchant 1 -Concentration ratio 1.00,Merchant 2 -Concentration ratio 1.00,Merchant 3 -Concentration ratio 1.00.


-- ===================================================================
-- PATTERN 9:STRUCTURING
-- What I'm looking for:Users making 10+ transactions of exactly 9999.
-- Expected suspects:Exactly 20
-- ===================================================================
SELECT
    user_id,
    COUNT(*)as total_structured_transactions
FROM transactions
WHERE amount=9999
GROUP BY
    user_id
HAVING COUNT(*)>=10
ORDER BY
    total_structured_transactions desc;

-- My findings:
-- 20 suspect users were flagged for structuring.
-- Top 3 users:user 14680(25 structured transactions),user 14690(25 structured transactions),user 14693(22 structured transactions).


-- ==================================================================================================
-- PATTERN 10:DORMANT-THEN-ACTIVE ACCOUNTS
-- What I'm looking for:Users returning after a gap of 90+ days,followed by at least 15 transactions.
-- Expected suspects:Approximately 25–27
-- ==================================================================================================
WITH transaction_gaps as(
    SELECT
        user_id,txn_time,
        LAG(txn_time) OVER(
            PARTITION BY user_id
            ORDER BY txn_time
        )as previous_txn_time
    FROM transactions
),
qualifying_gaps as(
    SELECT
        user_id,
        MIN(txn_time)as return_date
    FROM transaction_gaps
    WHERE previous_txn_time IS NOT NULL
      AND DATEDIFF(txn_time,previous_txn_time)>=90
    GROUP BY user_id
)
SELECT
    q.user_id,q.return_date,
    COUNT(t.txn_id)as post_return_transactions
FROM qualifying_gaps q
JOIN transactions t
    ON t.user_id=q.user_id
   AND t.txn_time>=q.return_date
GROUP BY
    q.user_id,q.return_date
HAVING COUNT(t.txn_id)>=15
ORDER BY
    post_return_transactions desc;

-- My findings:
-- 26 suspect users were flagged for dormant-then-active activity.
-- Top 3 users:user 14526(55 post-return transactions),user 14701(28 post-return transactions),user 14708(28 post-return transactions).


-- ================================================================================================================
-- PATTERN 11:TRANSACTION VELOCITY SPIKE
-- What I'm looking for:Users whose peak monthly transaction count is at least 5 times their average monthly count.
-- Expected suspects:Approximately 35–45
-- ================================================================================================================
WITH RECURSIVE months as(
    SELECT DATE('2024-01-01')as month_start
    UNION ALL
    SELECT DATE_ADD(month_start,INTERVAL 1 MONTH)
    FROM months
    WHERE month_start<'2024-05-01'
),
monthly_counts as(
    SELECT
        u.user_id,m.month_start,
        COUNT(t.txn_id)as monthly_transactions
    FROM (SELECT DISTINCT user_id FROM transactions) u
    CROSS JOIN months m
    LEFT JOIN transactions t
        ON t.user_id=u.user_id
        AND t.txn_time>=m.month_start
        AND t.txn_time<DATE_ADD(m.month_start,INTERVAL 1 MONTH)
    GROUP BY
        u.user_id,m.month_start
),
user_statistics as(
    SELECT
        user_id,
        AVG(monthly_transactions)as average_monthly_transactions,
        MAX(monthly_transactions)as peak_monthly_transactions
    FROM monthly_counts
    GROUP BY user_id
)
SELECT
    user_id,
    ROUND(average_monthly_transactions,2)as average_monthly_transactions,
    peak_monthly_transactions
FROM user_statistics
WHERE peak_monthly_transactions>=5*average_monthly_transactions
    AND peak_monthly_transactions>=20
ORDER BY peak_monthly_transactions desc;

-- My findings:
-- 18 suspect users were identified.
-- Top 3 users:user 14556(average 12.00,peak 60 transactions),user 14569(average 12.00,peak 60 transactions),user 14564(average 11.80,peak 59 transactions).


-- =========================================================================================
-- PATTERN 12:GEOGRAPHIC IMPOSSIBILITY
-- What I'm looking for:Users making transactions in two different cities within 60 minutes.
-- Expected suspects:15
-- =========================================================================================
WITH transaction_sequence as(
    SELECT
        user_id,city,txn_time,
        LAG(city) OVER(
            PARTITION BY user_id
            ORDER BY txn_time
        )as previous_city,
        LAG(txn_time) OVER(
            PARTITION BY user_id
            ORDER BY txn_time
        )as previous_txn_time
    FROM transactions
),
geographic_flags as(
    SELECT
        user_id,previous_city,
        city as current_city,
        previous_txn_time,txn_time,
        TIMESTAMPDIFF(
            MINUTE,
            previous_txn_time,
            txn_time
        )as minutes_apart
    FROM transaction_sequence
    WHERE previous_city IS NOT NULL
        AND city <> previous_city
        AND TIMESTAMPDIFF(
            MINUTE,
            previous_txn_time,
            txn_time
        )<=60
)
SELECT
    user_id,
    COUNT(*)as suspicious_transaction_pairs
FROM geographic_flags
GROUP BY user_id
ORDER BY suspicious_transaction_pairs desc;

-- My findings:
-- Exactly 15 suspect users were identified.
-- Users with the highest suspicious transaction pairs:user 14755(8 suspicious transaction pairs),user 14743(7 suspicious transaction pairs),user 14746(7 suspicious transaction pairs).