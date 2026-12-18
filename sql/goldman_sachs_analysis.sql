-- ============================================================
-- Goldman Sachs Consumer Finance - Capstone Part 1: SQL Analysis
-- Database: goldman_sachs (MySQL 8)
-- ============================================================
USE goldman_sachs;

-- SECTION 1: DATA LOADING CHECKS
SELECT 'loan' AS tbl, COUNT(*) AS row_count FROM loan
UNION ALL SELECT 'customer', COUNT(*) FROM customer
UNION ALL SELECT 'state_region', COUNT(*) FROM state_region
UNION ALL SELECT 'loan_purposes', COUNT(*) FROM loan_purposes;

SELECT loan_status, COUNT(*) AS loans
FROM loan GROUP BY loan_status ORDER BY loans DESC;

SELECT COUNT(*) AS loans_without_customer
FROM loan l
LEFT JOIN customer c ON l.customer_id = c.customer_id
WHERE c.customer_id IS NULL;

-- SECTION 2: DATA CLEANING
SET SQL_SAFE_UPDATES = 0;

ALTER TABLE loan
    ADD COLUMN issue_dt    DATE,
    ADD COLUMN term_months INT,
    ADD COLUMN type_clean  VARCHAR(20);

UPDATE loan
SET issue_dt    = STR_TO_DATE(CONCAT('01-', issue_d), '%d-%b-%y'),
    term_months = CAST(SUBSTRING_INDEX(TRIM(term), ' ', 1)
                       AS UNSIGNED),
    type_clean  = CASE
        WHEN UPPER(TRIM(type)) = 'INDIVIDUAL' THEN 'Individual'
        WHEN UPPER(TRIM(type)) IN ('JOINT', 'JOINT APP')
             THEN 'Joint'
        WHEN UPPER(TRIM(type)) = 'DIRECT_PAY' THEN 'Direct Pay'
        ELSE type
    END;

-- Verify: expect 0 failed rows
SELECT COUNT(*) AS failed_rows FROM loan
WHERE issue_dt IS NULL OR term_months IS NULL
   OR type_clean IS NULL;

-- issue_year: check, then convert DOUBLE -> INT
SELECT SUM(issue_year IS NULL)            AS missing_years,
       SUM(issue_year <> FLOOR(issue_year)) AS non_whole_years,
       SUM(issue_year <> YEAR(issue_dt))    AS mismatched_years,
       MIN(issue_year), MAX(issue_year)
FROM loan;
ALTER TABLE loan MODIFY issue_year INT;

-- customer_id: TEXT -> VARCHAR with exact matching + index
ALTER TABLE loan
    MODIFY customer_id VARCHAR(255) COLLATE utf8mb4_bin;
ALTER TABLE customer
    MODIFY customer_id VARCHAR(255) COLLATE utf8mb4_bin;
CREATE INDEX idx_loan_customer ON loan(customer_id);
CREATE INDEX idx_customer_id   ON customer(customer_id);

-- Join must be exactly 1:1 -> expect 270,299
SELECT COUNT(*) AS joined_rows
FROM loan l JOIN customer c ON l.customer_id = c.customer_id;

-- Helper files can be rebuilt from the main tables
SELECT issue_year, COUNT(*) AS loan_count
FROM loan GROUP BY issue_year ORDER BY issue_year;

SELECT COUNT(*) AS rows_rebuilt
FROM loan l JOIN state_region sr ON l.state = sr.state;

-- SECTION 3: FLAGS VIEW (metric definitions, written once)
CREATE OR REPLACE VIEW loan_flags AS
SELECT
    l.loan_id, l.customer_id, l.loan_status, l.grade,
    l.purpose, l.state, sr.subregion, sr.region,
    l.type_clean, l.issue_dt, l.issue_year, l.term_months,
    l.loan_amount, l.funded_amount, l.int_rate, l.installment,
    c.annual_inc, c.home_ownership, c.verification_status,
    c.emp_length,
    CASE WHEN l.loan_status IN ('Charged Off','Default')
         THEN 1 ELSE 0 END AS is_bad,
    CASE WHEN l.loan_status IN ('Fully Paid','Charged Off',
         'Default') THEN 1 ELSE 0 END AS is_resolved,
    CASE WHEN l.loan_status = 'Fully Paid'
         THEN 1 ELSE 0 END AS is_paid,
    CASE WHEN l.loan_status IN ('In Grace Period',
         'Late (16-30 days)','Late (31-120 days)')
         THEN 1 ELSE 0 END AS is_delinquent,
    CASE WHEN l.loan_status IN ('Current','In Grace Period',
         'Late (16-30 days)','Late (31-120 days)')
         THEN 1 ELSE 0 END AS is_open,
    CASE WHEN l.loan_status IN ('Late (31-120 days)',
         'Default','Charged Off') THEN 1 ELSE 0 END AS is_npl,
    l.installment * l.term_months - l.funded_amount
         AS scheduled_interest,
    l.installment * 12 / NULLIF(c.annual_inc, 0) AS pti,
    CASE
        WHEN c.annual_inc <  45000 THEN '1. Under 45k'
        WHEN c.annual_inc <  60000 THEN '2. 45k-60k'
        WHEN c.annual_inc <  75000 THEN '3. 60k-75k'
        WHEN c.annual_inc < 100000 THEN '4. 75k-100k'
        ELSE '5. 100k+'
    END AS income_band,
    CASE WHEN l.grade IN ('E','F','G')
           OR l.installment * 12 / NULLIF(c.annual_inc, 0) > 0.15
           OR l.loan_status IN ('In Grace Period',
              'Late (16-30 days)','Late (31-120 days)')
         THEN 1 ELSE 0 END AS is_high_risk
FROM loan l
LEFT JOIN customer c      ON l.customer_id = c.customer_id
LEFT JOIN state_region sr ON l.state = sr.state;

-- Checkpoints: 270,299 / 17,863 / 94,224 / 19.0 / 6.6 / 0
SELECT COUNT(*) AS total_loans,
       SUM(is_bad) AS bad_loans,
       SUM(is_resolved) AS resolved_loans,
       ROUND(SUM(is_bad) / SUM(is_resolved) * 100, 1)
           AS bad_rate_resolved,
       ROUND(SUM(is_bad) / COUNT(*) * 100, 1) AS bad_rate_all,
       SUM(region IS NULL) AS loans_without_region
FROM loan_flags;

-- SECTION 4: BUSINESS QUESTIONS

-- Q1: Customer demographics by region
WITH by_region AS (
    SELECT
        region,
        COUNT(DISTINCT customer_id) AS unique_customers,
        AVG(annual_inc)             AS avg_income,
        SUM(CASE WHEN grade IN ('A','B') THEN 1 ELSE 0 END)
            * 100.0 / COUNT(*)      AS prime_share_pct,
        SUM(CASE WHEN grade IN ('E','F','G') THEN 1 ELSE 0 END)
            * 100.0 / COUNT(*)      AS subprime_share_pct
    FROM loan_flags
    GROUP BY region
)
SELECT
    region,
    unique_customers,
    ROUND(avg_income, 0)         AS avg_annual_income,
    ROUND(prime_share_pct, 1)    AS prime_share_pct,
    ROUND(subprime_share_pct, 1) AS subprime_share_pct,
    RANK() OVER (ORDER BY prime_share_pct DESC) AS prime_rank
FROM by_region
ORDER BY prime_rank;

-- Q2a: Portfolio health - count and % per status
SELECT
    loan_status,
    COUNT(*) AS loans,
    ROUND(COUNT(*) * 100.0
          / SUM(COUNT(*)) OVER (), 2) AS pct_of_loans
FROM loan_flags
GROUP BY loan_status
ORDER BY loans DESC;

-- Q2b: Bad-loan rate on all loans vs resolved loans
SELECT
    COUNT(*)         AS total_loans,
    SUM(is_resolved) AS resolved_loans,
    SUM(is_bad)      AS bad_loans,
    ROUND(SUM(is_bad) * 100.0 / COUNT(*), 1)
        AS bad_rate_all_loans,
    ROUND(SUM(is_bad) * 100.0 / SUM(is_resolved), 1)
        AS bad_rate_resolved
FROM loan_flags;

-- Q3a: Risk flag rule (1 point per warning sign)
WITH scored AS (
    SELECT
        loan_flags.*,
          CASE WHEN grade IN ('E','F','G') THEN 1 ELSE 0 END
        + CASE WHEN annual_inc < 45000     THEN 1 ELSE 0 END
        + CASE WHEN loan_amount > 20000    THEN 1 ELSE 0 END
        + CASE WHEN pti > 0.15             THEN 1 ELSE 0 END
          AS risk_points
    FROM loan_flags
)
SELECT
    CASE
        WHEN risk_points >= 2 THEN 'High'
        WHEN risk_points = 1  THEN 'Medium'
        ELSE 'Low'
    END AS risk_flag,
    COUNT(*) AS loans,
    ROUND(COUNT(*) * 100.0
          / SUM(COUNT(*)) OVER (), 1) AS pct_of_loans,
    ROUND(SUM(funded_amount), 0)      AS total_funded,
    ROUND(SUM(is_bad) * 100.0
          / SUM(is_resolved), 1)      AS bad_rate_pct
FROM scored
GROUP BY risk_flag
ORDER BY bad_rate_pct DESC;

-- Q3b: Bad-loan rate by number of risk points
WITH scored AS (
    SELECT
        loan_flags.*,
          CASE WHEN grade IN ('E','F','G') THEN 1 ELSE 0 END
        + CASE WHEN annual_inc < 45000     THEN 1 ELSE 0 END
        + CASE WHEN loan_amount > 20000    THEN 1 ELSE 0 END
        + CASE WHEN pti > 0.15             THEN 1 ELSE 0 END
          AS risk_points
    FROM loan_flags
)
SELECT
    risk_points,
    COUNT(*) AS loans,
    ROUND(SUM(is_bad) * 100.0
          / SUM(is_resolved), 1) AS bad_rate_pct
FROM scored
GROUP BY risk_points
ORDER BY risk_points;

-- Q4: 5 safest and 5 riskiest states (min 500 loans)
WITH state_stats AS (
    SELECT
        state,
        COUNT(*)                               AS loans,
        SUM(is_bad) * 100.0 / SUM(is_resolved) AS bad_rate,
        AVG(loan_amount)                       AS avg_loan_amount,
        AVG(int_rate) * 100                    AS avg_int_rate
    FROM loan_flags
    GROUP BY state
    HAVING COUNT(*) >= 500
),
ranked AS (
    SELECT *,
        RANK() OVER (ORDER BY bad_rate ASC)  AS safest_rank,
        RANK() OVER (ORDER BY bad_rate DESC) AS riskiest_rank
    FROM state_stats
)
SELECT
    CASE WHEN safest_rank <= 5 THEN 'Lowest risk'
         ELSE 'Highest risk' END AS risk_group,
    state, loans,
    ROUND(bad_rate, 1)        AS bad_rate_pct,
    ROUND(avg_loan_amount, 0) AS avg_loan_amount,
    ROUND(avg_int_rate, 2)    AS avg_int_rate_pct
FROM ranked
WHERE safest_rank <= 5 OR riskiest_rank <= 5
ORDER BY bad_rate;

-- Q5a: Yearly totals with YoY growth % (LAG)
WITH yearly AS (
    SELECT
        issue_year,
        COUNT(*)           AS total_loans,
        SUM(funded_amount) AS total_funded
    FROM loan_flags
    GROUP BY issue_year
)
SELECT
    issue_year,
    total_loans,
    ROUND(total_funded, 0) AS total_funded,
    ROUND((total_loans
           - LAG(total_loans) OVER (ORDER BY issue_year))
          * 100.0
          / LAG(total_loans) OVER (ORDER BY issue_year), 1)
        AS loan_growth_pct,
    ROUND((total_funded
           - LAG(total_funded) OVER (ORDER BY issue_year))
          * 100.0
          / LAG(total_funded) OVER (ORDER BY issue_year), 1)
        AS funded_growth_pct
FROM yearly
ORDER BY issue_year;

-- Q5b: Fastest-growing purposes by funded amount, 2015-2019
WITH by_purpose AS (
    SELECT
        purpose,
        SUM(CASE WHEN issue_year = 2015
                 THEN funded_amount ELSE 0 END) AS funded_2015,
        SUM(CASE WHEN issue_year = 2019
                 THEN funded_amount ELSE 0 END) AS funded_2019
    FROM loan_flags
    GROUP BY purpose
)
SELECT
    purpose,
    ROUND(funded_2015, 0)               AS funded_2015,
    ROUND(funded_2019, 0)               AS funded_2019,
    ROUND(funded_2019 - funded_2015, 0) AS growth_amount,
    ROUND((funded_2019 - funded_2015) * 100.0
          / NULLIF(funded_2015, 0), 1)  AS growth_pct
FROM by_purpose
ORDER BY growth_pct DESC;

-- Q6a: Borrower profile by home ownership
SELECT
    home_ownership,
    COUNT(*)                   AS loans,
    ROUND(AVG(loan_amount), 0) AS avg_loan_amount,
    ROUND(SUM(is_paid) * 100.0
          / SUM(is_resolved), 1) AS repayment_rate_pct,
    ROUND(SUM(is_bad) * 100.0
          / SUM(is_resolved), 1) AS bad_rate_pct
FROM loan_flags
GROUP BY home_ownership
ORDER BY loans DESC;

-- Q6b: Borrower profile by verification status
SELECT
    verification_status,
    COUNT(*)                   AS loans,
    ROUND(AVG(loan_amount), 0) AS avg_loan_amount,
    ROUND(SUM(is_paid) * 100.0
          / SUM(is_resolved), 1) AS repayment_rate_pct,
    ROUND(SUM(is_bad) * 100.0
          / SUM(is_resolved), 1) AS bad_rate_pct
FROM loan_flags
GROUP BY verification_status
ORDER BY bad_rate_pct DESC;

-- Q6c: Evidence - are verified borrowers riskier
--      before the loan starts?
SELECT
    verification_status,
    ROUND(AVG(loan_amount), 0)    AS avg_loan_amount,
    ROUND(AVG(int_rate) * 100, 2) AS avg_int_rate_pct,
    ROUND(SUM(CASE WHEN grade IN ('E','F','G')
                   THEN 1 ELSE 0 END) * 100.0
          / COUNT(*), 1)          AS subprime_pct,
    ROUND(AVG(pti) * 100, 1)      AS avg_pti_pct
FROM loan_flags
GROUP BY verification_status;

-- Q7a: Average interest rate by grade
SELECT grade,
       COUNT(*)                      AS loans,
       ROUND(AVG(int_rate) * 100, 2) AS avg_int_rate_pct
FROM loan_flags
GROUP BY grade
ORDER BY grade;

-- Q7b: Average interest rate by purpose
SELECT purpose,
       COUNT(*)                      AS loans,
       ROUND(AVG(int_rate) * 100, 2) AS avg_int_rate_pct
FROM loan_flags
GROUP BY purpose
ORDER BY avg_int_rate_pct DESC;

-- Q7c: Average interest rate by region
SELECT region,
       COUNT(*)                      AS loans,
       ROUND(AVG(int_rate) * 100, 2) AS avg_int_rate_pct
FROM loan_flags
GROUP BY region
ORDER BY avg_int_rate_pct DESC;

-- Q7d: Interest rate vs bad-loan rate by grade
WITH grade_stats AS (
    SELECT
        grade,
        COUNT(*)                      AS loans,
        ROUND(AVG(int_rate) * 100, 2) AS avg_int_rate_pct,
        ROUND(SUM(is_bad) * 100.0
              / SUM(is_resolved), 1)  AS bad_rate_pct
    FROM loan_flags
    GROUP BY grade
)
SELECT
    grade, loans, avg_int_rate_pct, bad_rate_pct,
    ROUND(avg_int_rate_pct
          - LAG(avg_int_rate_pct) OVER (ORDER BY grade), 2)
        AS rate_step_from_prev,
    ROUND(bad_rate_pct
          - LAG(bad_rate_pct) OVER (ORDER BY grade), 1)
        AS risk_step_from_prev
FROM grade_stats
ORDER BY grade;

-- Q8: Purpose ranks, bad-loan rate, share of principal lost
WITH by_purpose AS (
    SELECT
        purpose,
        COUNT(*)           AS loans,
        SUM(funded_amount) AS funded,
        SUM(is_bad)        AS bad_loans,
        SUM(is_resolved)   AS resolved_loans,
        SUM(CASE WHEN is_bad = 1
                 THEN funded_amount ELSE 0 END) AS principal_lost
    FROM loan_flags
    GROUP BY purpose
)
SELECT
    purpose,
    loans,
    RANK() OVER (ORDER BY loans DESC)  AS rank_by_loans,
    ROUND(funded, 0)                   AS funded,
    RANK() OVER (ORDER BY funded DESC) AS rank_by_funded,
    ROUND(bad_loans * 100.0
          / NULLIF(resolved_loans, 0), 1) AS bad_rate_pct,
    ROUND(funded * 100.0
          / SUM(funded) OVER (), 1)       AS pct_of_funded,
    ROUND(principal_lost * 100.0
          / SUM(principal_lost) OVER (), 1)
        AS pct_of_principal_lost
FROM by_purpose
ORDER BY rank_by_funded;

-- Q9: Income vs default - risk by income band
SELECT
    income_band,
    COUNT(*)                      AS loans,
    ROUND(AVG(loan_amount), 0)    AS avg_loan_amount,
    ROUND(AVG(int_rate) * 100, 2) AS avg_int_rate_pct,
    ROUND(AVG(pti) * 100, 1)      AS avg_pti_pct,
    ROUND(SUM(is_bad) * 100.0
          / SUM(is_resolved), 1)  AS bad_rate_pct
FROM loan_flags
GROUP BY income_band
ORDER BY income_band;

-- Q10a: Delinquent loans - top 10 per state
WITH delinquent AS (
    SELECT
        customer_id, state, grade, loan_status,
        loan_amount, funded_amount, installment,
        ROUND(pti * 100, 1) AS pti_pct,
        CASE loan_status
            WHEN 'Late (31-120 days)' THEN 3
            WHEN 'Late (16-30 days)'  THEN 2
            ELSE 1                    -- In Grace Period
        END AS severity
    FROM loan_flags
    WHERE is_delinquent = 1
),
ranked AS (
    SELECT *,
        DENSE_RANK() OVER (
            PARTITION BY state
            ORDER BY severity DESC, funded_amount DESC
        ) AS state_rank
    FROM delinquent
)
SELECT state, state_rank, loan_status, grade, loan_amount,
       ROUND(installment, 2) AS installment, pti_pct,
       customer_id
FROM ranked
WHERE state_rank <= 10
ORDER BY state, state_rank;

-- Q10b: Total amount at risk by delinquency status
SELECT
    loan_status,
    COUNT(*)                     AS loans,
    ROUND(SUM(funded_amount), 0) AS amount_at_risk,
    ROUND(SUM(funded_amount) * 100.0
          / SUM(SUM(funded_amount)) OVER (), 1)
        AS pct_of_amount_at_risk
FROM loan_flags
WHERE is_delinquent = 1
GROUP BY loan_status
ORDER BY amount_at_risk DESC;
