SELECT COUNT(*)
from redflag.transactions;
SELECT COUNT(distinct user_id)
from redflag.transactions;
USE redflag;
-- PATTERN 1: VELOCITY FRAUD
-- Detect users making 30 or more transactions in a single day.
SELECT
    user_id,
    DATE(txn_time)as transaction_date,
    count(*)as total_transactions
FROM transactions
GROUP BY user_id,DATE(txn_time)
HAVING count(*)>=30
ORDER BY total_transactions desc;
-- Observation:
-- Users who have made more than 30 transactions in one day may be unusual and need checking.


-- PATTERN 2:ROUND AMOUNT TRANSACTIONS
-- Checking users who frequently make payments in round amounts.
SELECT
    user_id,
    count(*)as total_round_transactions
from transactions
WHERE amount in(100,200,500,1000,2000,5000,10000)
GROUP BY user_id
having count(*)>=15
ORDER BY total_round_transactions desc;
-- OBSERVATION:
-- This query helps identify users who frequently make payments using common round amounts.


-- PATTERN 3:CARD TESTING
-- Checking users who make many small transactions in one day.
SELECT
    user_id,
    DATE(txn_time)as transaction_date,
    count(*)as total_small_transactions
from transactions
WHERE amount<10
GROUP BY user_id,DATE(txn_time)
having count(*)>=30
ORDER BY total_small_transactions desc;
-- OBSERVATION:
-- This query helps identify users making too many small payments in a single day,which may indicate card testing.


-- PATTERN 4:CHECKING FAILED PAYMENTS
SELECT *
FROM transactions
where user_id in(
    SELECT user_id
    FROM transactions
    WHERE status='FAILED'
    GROUP BY user_id
    having count(*)>=20
);
-- OBSERVATION:
-- This displays transactions made by users who have 20 or more failed payments.


-- PATTERN 5:ODD HOUR TRANSACTIONS
-- Checking users who mostly make payments between 2 AM and 4 AM.
SELECT
    user_id,
    count(*) as total_transactions,
    SUM(HOUR(txn_time) BETWEEN 2 AND 4) AS odd_hour_transactions
FROM transactions
GROUP BY user_id
having count(*)>=30
AND odd_hour_transactions / total_transactions >= 0.80
ORDER BY odd_hour_transactions desc;
-- OBSERVATION:
-- This helps find users who make most of their payments during late-night hours.


-- PATTERN 6: MULE ACCOUNT ACTIVITY
-- Checking users who receive money frequently.
select
    user_id,
    count(*)as total_credit_transactions
FROM transactions
WHERE txn_type ='CREDIT'
GROUP BY user_id
having count(*)>=8
ORDER BY total_credit_transactions desc;
-- OBSERVATION:
-- This query helps identify users receiving money frequently,which may require further checking for suspicious activity.


-- PATTERN 7: REFUND ACTIVITY
-- Checking users who have a high number of refund transactions.
SELECT
    user_id,
    count(*) as total_transactions,
    sum(CASE WHEN txn_type='REFUND' THEN 1 ELSE 0 END)total_refunds
FROM transactions
GROUP BY user_id
having count(*)>=20
AND sum(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END)/count(*) >0.40
ORDER BY total_refunds desc;
-- OBSERVATION:
-- This query helps identify users with a high percentage of refund transactions.


-- PATTERN 8: MERCHANT COLLUSION
-- Checking whether a few users are making most of the transactions with the same merchant.
WITH user_merchant_count as(
    select
        merchant_id,
        user_id,
        count(*) as total_transactions
    FROM transactions
    GROUP BY merchant_id,user_id
),
merchant_total as(
    SELECT
        merchant_id,
        sum(total_transactions)as merchant_transactions
    FROM user_merchant_count
    GROUP BY merchant_id
),
ranked_users as(
    SELECT
        merchant_id,
        user_id,
        total_transactions,
        ROW_NUMBER() OVER (
            PARTITION BY merchant_id
            ORDER BY total_transactions DESC
        ) AS user_rank
    FROM user_merchant_count
)
SELECT
    r.merchant_id,
    SUM(r.total_transactions)as top_user_transactions,
    m.merchant_transactions
FROM ranked_users r
JOIN merchant_total m
    on r.merchant_id=m.merchant_id
WHERE r.user_rank<=5
GROUP BY r.merchant_id,m.merchant_transactions
HAVING sum(r.total_transactions)/m.merchant_transactions>0.60
ORDER BY top_user_transactions desc;
-- OBSERVATION:
-- This query helps find merchants where a small group of users is responsible for most of the transactions.


-- PATTERN 9: STRUCTURING TRANSACTIONS
-- Checking users who repeatedly make payments of Rs.9999.
select
    user_id,
    count(*)as total_transactions
FROM transactions
WHERE amount=9999
GROUP BY user_id
having count(*)>=10
ORDER BY total_transactions desc;
-- OBSERVATION:
-- This query helps identify users who repeatedly make transactions of the same amount, which may be suspicious.


-- PATTERN 10: DORMANT THEN ACTIVE USERS
-- Checking users who started making payments after a long gap.
select
    t1.user_id,
    MAX(t1.txn_time)as return_date,
    count(t2.txn_id)as total_transactions
FROM transactions t1
JOIN transactions t2
    on t1.user_id=t2.user_id
    and t2.txn_time>=t1.txn_time
WHERE NOT EXISTS(
    select 1
    FROM transactions t3
    WHERE t3.user_id=t1.user_id
    and t3.txn_time>t1.txn_time
    and t3.txn_time<DATE_ADD(t1.txn_time,INTERVAL 90 DAY)
)
GROUP BY t1.user_id,t1.txn_time
having count(t2.txn_id)>=15
ORDER BY total_transactions desc;
-- OBSERVATION:
-- This query helps identify users who became active again after a gap of 90 days or more.


-- PATTERN 11: SUDDEN INCREASE IN TRANSACTIONS
-- Checking users who made many transactions in a particular month.
SELECT
    user_id,
    MONTH(txn_time)as transaction_month,
    count(*)as total_transactions
FROM transactions
GROUP BY user_id,MONTH(txn_time)
having count(*)>=20
ORDER BY total_transactions desc;
-- OBSERVATION:
-- This query helps us find users who made a large number of transactions in a month.


-- PATTERN 12: DIFFERENT CITY TRANSACTIONS
-- Checking users who make payments from two different cities within 60 minutes.
select
    a.user_id,
    a.city as first_city,
    b.city as second_city,
    a.txn_time as first_time,
    b.txn_time as second_time
FROM transactions a,transactions b
WHERE a.user_id=b.user_id
and a.city<>b.city
anD a.txn_id<b.txn_id
and ABS(TIMESTAMPDIFF(minute,a.txn_time,b.txn_time))<=60;
-- OBSERVATION:
-- This query helps us find users making transactions from different cities within a short time.