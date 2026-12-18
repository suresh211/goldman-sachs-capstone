# A1 v1 output (basic prompt): AI response, unedited

Credit risk is the chance that a borrower won't repay in full. In this kind of data you judge it from two groups of columns:

* Inputs, known when the loan is made: grade, term, interest rate, income, payment-to-income (PTI), home ownership, employment length and purpose.
* Outcome, known later: `loan_status`.

The grade is the lender's own risk rating, from A (safest) to G (riskiest). The interest rate is the price of that risk. PTI is the share of monthly income that goes on this loan's repayment, so it shows whether the loan is affordable. A 60-month term is riskier than 36 months because there are more years for something to go wrong, and the loan balance comes down more slowly.

All five loans are for debt consolidation, so purpose doesn't separate them. The loan amounts below are my rough estimates from income, PTI, rate and term. They aren't in your data.

**Borrower 1: Low risk (Grade A, 8.2%, 60 months, Current)**
This is the strongest profile. The rate is low, PTI is modest at 8.1% (about £405 a month on roughly £20k), they have a mortgage and they've been employed 6 years. The only weak point is the 5-year term, which leaves a long time exposed to job loss or other shocks. The loan is being paid on time.

**Borrower 2: Moderate risk that turned out fine (Grade C, 14%, 36 months, Fully Paid)**
This borrower has the lowest PTI in the group (7%) and a short term on a smaller loan (about £13k). Renting is usually a slightly weaker signal than owning a home, because there's no property behind the borrower and it can point to less financial stability. Even so, this borrower repaid everything. A C grade means a higher probability of default, not that default is certain.

**Borrower 3: Elevated risk, early warning (Grade D, 19%, 36 months, In Grace Period)**
On paper this looks solid: they own their home outright, they've been employed 6 years and the term is short. But a 19% rate on a 3-year loan pushes PTI up to 8.6%. "In Grace Period" means a payment is overdue but still inside the short window before it officially counts as late. This is the first stage of missed payments, so it should be watched.

**Borrower 4: High-risk grade with strong affordability (Grade E, 21%, 60 months, Current)**
This is the most interesting case. They earn £177k and have the lowest PTI (6.4%), yet the grade is E. That tells you the grade is driven by things not in this table, such as credit score, past missed payments, other debts or high credit-card use. PTI only counts this loan. A borrower can look affordable on PTI and still owe a lot elsewhere, which debt-to-income would capture. It's also the largest loan (about £35k) over the longest term, so any loss would be bigger.

**Borrower 5: Very high risk that defaulted (Grade G, 26.8%, 60 months, Charged Off)**
Every risk factor points the same way here: the worst grade, the highest rate, the highest PTI (12.4%), the lowest income and the long term. On roughly £19k borrowed, they would have repaid about £35k in total. A rate that high can push a weak borrower closer to default. "Charged Off" means the lender gave up collecting and wrote the loan off as a loss. Ten or more years in work and having a mortgage weren't enough to make up for the rest.

**What this shows for your analysis:**

* Outcomes worsen as the grade gets worse (A Current → D Grace Period → G Charged Off), which is the pattern the grade is meant to predict.
* PTI alone doesn't explain risk, as Borrower 4 shows. Pair it with grade and, if your dataset has them, DTI and FICO score.
* Don't use `loan_status` as an input when judging risk. It's what you're trying to predict, so using it would be data leakage.
* Five rows show a pattern but don't prove it. You'd confirm it by computing the default rate by grade across the full dataset (charged off ÷ completed loans).
