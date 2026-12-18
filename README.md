# Goldman Sachs Consumer Finance – Loan Portfolio Risk Analysis

Capstone project analysing a consumer loan portfolio of **270,299 loans ($4.17bn, 2012–2019)** to find where credit risk sits, what drives bad loans, and how much money is currently at risk.

**Tools:** MySQL · Python (pandas, seaborn, matplotlib) · Power BI (DAX) · Generative AI

---

## Key findings

| Finding | Number |
|---|---|
| Bad-loan rate (Charged Off or Default ÷ resolved loans) | **19.0%** |
| Bad-loan rate by grade | **5.8% (A) → 48.1% (G)** |
| 60-month vs 36-month loans | **31.4% vs 15.0%** |
| Renters on 60-month loans vs mortgage holders on 36-month loans | **39.9% vs 12.1%** |
| Delinquent loans today | **5,614 (3.2% of open loans)** |
| Amount at risk | **$93.4M**, of which **$52.8M** is 31–120 days late |
| High-risk open loans (grade E–G, PTI > 15% or delinquent) | **27,399 (15.6%), $561.8M** |

**Recommendations:** tighten approval and pricing for grades E–G, limit 60-month terms for higher-risk borrowers, focus collections on loans 31–120 days late, and add affordability (PTI) to risk monitoring.

---

## Repository structure

```
goldman-sachs-capstone/
├── sql/
│   ├── csv_to_sql.py                  # loads the CSVs into MySQL
│   ├── goldman_sachs_analysis.sql     # cleaning, loan_flags view, Q1–Q10
│   └── Goldman_Sachs_SQL_Analysis.pptx
├── python/
│   └── goldman_sachs_eda.ipynb        # exploratory data analysis
├── powerbi/
│   ├── capstone.pbix                  # 6-page dashboard + drill-through, tooltip and About pages
│   ├── capstone.pdf
│   └── screenshots/
├── genai/
│   ├── A1_v1_output.md, A1_v2_output.md, A1_v3_output.md
│   ├── A1_comparison.md               # prompt versions compared and fact-checked
│   ├── A2_text_to_sql.md              # AI-written SQL, corrected and verified
│   ├── A3_cro_summary.md              # 150-word CRO summary, fact-checked
│   ├── risk_alert.py                  # automated high-risk watchlist
│   ├── risk_alert_run.ipynb
│   ├── option2_risk_alert.md          # script outputs + AI response, fact-checked
│   ├── prompt_log.md
│   └── reflection.md
└── report/
    └── Consumer_loan_portfolio_risk_review.pdf
```

---

## Parts of the project

**1. SQL (MySQL).** Loaded four tables (loan, customer, state_region, loan_purposes) into a `goldman_sachs` database, cleaned them, built a `loan_flags` view, and answered 10 business questions using CTEs, window functions (LAG, RANK, DENSE_RANK) and joins.

**2. Python EDA.** Explored distributions, bad-loan rates by grade, term, income band, payment-to-income (PTI), home ownership and region, and tested five hypotheses. The results match the SQL figures.

**3. Power BI dashboard.** Six pages (Portfolio Overview, Customer Risk, Loan Purpose, Regional Trends, Repayment and Delinquency, Financial Performance) with 20+ DAX measures, synced slicers, drill-downs (Region → Subregion → State, Year → Quarter → Month), a drill-through page by grade, a map tooltip page, an About page and a 12-month funding forecast.

**4. Generative AI.** Used AI for a borrower risk explainer (three prompt versions), text-to-SQL, a summary for the Chief Risk Officer and a response to an automated risk alert. Every AI output was checked against the SQL or Python results; the errors found and fixes made are recorded in `prompt_log.md`.

**5. Report.** A 2–3 page risk review for leadership with findings, current exposure and recommendations.

---

## Definitions

| Term | Definition |
|---|---|
| Bad loan | Charged Off or Default |
| Bad-loan rate | Bad loans ÷ resolved loans (Fully Paid, Charged Off, Default) |
| Delinquent | In Grace Period, Late (16–30 days), Late (31–120 days) |
| Amount at risk | Funded amount of delinquent loans |
| NPL | Late (31–120 days), Default, Charged Off |
| PTI | Installment × 12 ÷ annual income |

---

## How to run

1. Create a MySQL database called `goldman_sachs`.
2. Put the course CSV files in the project folder (they are **not** included in this repository).
3. In `sql/csv_to_sql.py`, replace `your_password` with your MySQL password, then run it to load the tables.
4. Run `sql/goldman_sachs_analysis.sql` in MySQL Workbench.
5. Run `python/goldman_sachs_eda.ipynb`; it writes `loans_clean.csv`.
6. From the `genai` folder, run `python risk_alert.py` to create the watchlist, summary and chart in `genai/output/`.
7. Open `powerbi/capstone.pbix` in Power BI Desktop.

---

## Data privacy

- The raw data and `loans_clean.csv` are not included in this repository.
- `high_risk_watchlist.csv` contains customer IDs and is excluded (internal use only).
- Only anonymised samples (Borrower 1–5) and aggregated tables were used in AI prompts.

---

**Author:** Suresh Deuja · [LinkedIn](https://www.linkedin.com/in/suresh-deuja-209305391)
