# A2: Text-to-SQL

## Method
The AI was given the business definitions and three questions. It received **no data rows**, only the table and column names. Each query it wrote was reviewed, corrected where needed, run in MySQL Workbench (database `goldman_sachs`) and checked against results from the SQL and Python parts of the project.

Definitions given to the AI:
- Bad loan = `loan_status` 'Charged Off' or 'Default'
- Resolved loan = 'Fully Paid', 'Charged Off' or 'Default'
- Bad-loan rate = bad ÷ resolved × 100, rounded to 1 decimal
- Delinquent = 'In Grace Period', 'Late (16-30 days)', 'Late (31-120 days)'

---

## Q1. What is the bad-loan rate for each grade, A to G?

**AI query (ran without changes):**
```sql
SELECT
    grade,
    COUNT(*) AS resolved_loans,
    SUM(loan_status IN ('Charged Off', 'Default')) AS bad_loans,
    ROUND(100 * SUM(loan_status IN ('Charged Off', 'Default')) / COUNT(*), 1) AS bad_loan_rate_pct
FROM loan
WHERE loan_status IN ('Fully Paid', 'Charged Off', 'Default')
GROUP BY grade
ORDER BY grade;
```

**Result:**

| Grade | Resolved | Bad | Bad-loan rate |
|---|---|---|---|
| A | 16,671 | 968 | 5.8% |
| B | 26,897 | 3,300 | 12.3% |
| C | 26,580 | 5,567 | 20.9% |
| D | 14,494 | 4,128 | 28.5% |
| E | 6,666 | 2,541 | 38.1% |
| F | 2,245 | 1,036 | 46.1% |
| G | 671 | 323 | 48.1% |

**Verification:** ✅ All seven rates match SQL Q2. The totals match the project checkpoints: 94,224 resolved and 17,863 bad loans.

**Review:** The logic is correct. It uses the resolved-only denominator, and `SUM(condition)` counts the true rows. The AI marked the table name with "CHECK", which shows it was guessing at the schema.

---

## Q2. Which 5 states have the highest funded amount at risk on delinquent loans?

**AI query (ran without changes):**
```sql
SELECT
    state,
    COUNT(*) AS delinquent_loans,
    SUM(funded_amount) AS funded_amount_at_risk
FROM loan
WHERE loan_status IN ('In Grace Period', 'Late (16-30 days)', 'Late (31-120 days)')
GROUP BY state
ORDER BY funded_amount_at_risk DESC
LIMIT 5;
```

**Result:**

| State | Delinquent loans | Amount at risk |
|---|---|---|
| CA | 806 | $14,260,950 |
| NY | 523 | $8,405,000 |
| TX | 452 | $7,512,625 |
| FL | 451 | $7,257,375 |
| NJ | 231 | $4,100,175 |

**Verification:** ✅ The top 5 total $41.5M (44% of the $93.4M at risk) and 2,463 of the 5,614 delinquent loans, both within the portfolio totals. The ranking follows state loan volume, as expected. California was cross-checked in Power BI (Regional Trends map tooltip: Amount at Risk for CA).

**Review:** The logic is correct and matches the project's "amount at risk" definition (funded amount of delinquent loans). The AI flagged three column and table names with "CHECK", because it had not seen the schema.

---

## Q3. What is the bad-loan rate for each combination of term and home ownership?

**AI query (original):**
```sql
SELECT
    TRIM(term) AS term,
    home_ownership,
    COUNT(*) AS resolved_loans,
    SUM(loan_status IN ('Charged Off', 'Default')) AS bad_loans,
    ROUND(100 * SUM(loan_status IN ('Charged Off', 'Default')) / COUNT(*), 1) AS bad_loan_rate_pct
FROM loans
WHERE loan_status IN ('Fully Paid', 'Charged Off', 'Default')
GROUP BY TRIM(term), home_ownership
ORDER BY term, bad_loan_rate_pct DESC;
```

**Errors found:**
1. Wrong table name: `loans` instead of `loan`.
2. It assumed `home_ownership` is in the loan table, but it is in `customer`, so the query fails with "Unknown column".
3. The small ANY, OTHER and NONE groups (< 0.2% of loans) would appear with unreliable rates.

**Corrected query:**
```sql
SELECT
    TRIM(l.term) AS term,
    c.home_ownership,
    COUNT(*) AS resolved_loans,
    SUM(l.loan_status IN ('Charged Off', 'Default')) AS bad_loans,
    ROUND(100 * SUM(l.loan_status IN ('Charged Off', 'Default')) / COUNT(*), 1) AS bad_loan_rate_pct
FROM loan l
JOIN customer c ON l.customer_id = c.customer_id
WHERE l.loan_status IN ('Fully Paid', 'Charged Off', 'Default')
  AND c.home_ownership IN ('MORTGAGE', 'OWN', 'RENT')
GROUP BY TRIM(l.term), c.home_ownership
ORDER BY term, bad_loan_rate_pct DESC;
```

**Result:**

| Term | Home ownership | Resolved | Bad | Bad-loan rate |
|---|---|---|---|---|
| 36 months | RENT | 29,698 | 5,369 | 18.1% |
| 36 months | OWN | 7,995 | 1,291 | 16.1% |
| 36 months | MORTGAGE | 33,857 | 4,088 | 12.1% |
| 60 months | RENT | 7,076 | 2,824 | 39.9% |
| 60 months | OWN | 2,248 | 701 | 31.2% |
| 60 months | MORTGAGE | 13,294 | 3,586 | 27.0% |

**Verification:** ✅ Rolled up, the six rows reproduce the earlier results exactly:

| Check | From this query | Earlier SQL/Python |
|---|---|---|
| 36 months | 10,748 ÷ 71,550 = 15.0% | 15.0% |
| 60 months | 7,111 ÷ 22,618 = 31.4% | 31.4% |
| Rent | 8,193 ÷ 36,774 = 22.3% | 22.3% |
| Own | 1,992 ÷ 10,243 = 19.4% | 19.4% |
| Mortgage | 7,674 ÷ 47,151 = 16.3% | 16.3% |
| Resolved total | 94,168 | 94,224 (56 ANY/OTHER/NONE loans excluded) |

**Insight:** renters on 60-month loans (39.9%) go bad 3.3× as often as mortgage holders on 36-month loans (12.1%). Term and home ownership add to each other's effect.

---

## Lessons
- The AI wrote correct **logic** for all three questions (the right denominators, filters and aggregation), but it **guessed the schema**: table names, which table holds which column, and column names. Every "CHECK" comment marked a guess.
- One of the three queries (Q3) failed as written. It needed a table-name fix and a JOIN that the AI didn't know was required.
- **Lesson:** text-to-SQL output must always be run and reconciled against known totals before it is trusted. Giving the AI the full schema (`SHOW COLUMNS` output) up front would prevent most of these errors.
