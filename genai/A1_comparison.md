# A1: Risk explainer, prompt comparison

## Data sent to the AI
Five anonymised borrowers (Borrower 1 to 5). No `customer_id`; income rounded to the nearest $1,000. All five are debt-consolidation loans (60% of the portfolio).

| Borrower | Grade | Term | Rate | Income | PTI | Home | Emp length | Status |
|---|---|---|---|---|---|---|---|---|
| 1 | A | 60 months | 8.2% | 60,000 | 8.1% | Mortgage | 6 years | Current |
| 2 | C | 36 months | 14.0% | 75,000 | 7.0% | Rent | 7 years | Fully Paid |
| 3 | D | 36 months | 19.0% | 76,000 | 8.6% | Own | 6 years | In Grace Period |
| 4 | E | 60 months | 21.0% | 177,000 | 6.4% | Mortgage | 4 years | Current |
| 5 | G | 60 months | 26.8% | 56,000 | 12.4% | Mortgage | 10+ years | Charged Off |

## Prompt versions
- **v1 (basic):** the data only, asking the AI to "explain the credit risk".
- **v2 (context):** a credit-analyst role plus portfolio benchmarks from SQL (bad-loan rate by grade, term and home ownership; PTI > 15% threshold; 19.0% overall).
- **v3 (structured):** the role, explicit HIGH/MEDIUM/LOW rating rules, "use only these numbers", a 60-word limit and a fixed table output.

## Fact-check of each output

**v1**
- ❌ Used £ instead of $ (US data).
- ❌ Invented loan amounts (~£20k, ~£35k) that are not in the data.
- ❌ Contradicted itself: called Borrower 2's 7% "the lowest PTI", then gave Borrower 4 the lowest at 6.4%.
- ❌ No consistent risk scale; mentioned DTI and FICO, which are not in the dataset.
- ✅ Correctly warned that `loan_status` is an outcome, not an input (data leakage).

**v2**
- ✅ Ratios correct against SQL: grade A < ⅓ of average (5.8 ÷ 19.0), 60-month ≈ 2× 36-month (31.4 ÷ 15.0), grade D ≈ 1.5× average, A→G ≈ 8× (48.1 ÷ 5.8).
- ✅ Useful caveat that single-factor benchmarks cannot be added together.
- ❌ Still used £ and an invented £35k loan amount.
- ❌ Repeated the "lowest PTI (7%)" error for Borrower 2.
- ⚠️ Rated delinquent Borrower 3 only "above average" (no rating rule was given).

**v3**
- ✅ All five ratings correct under the project's high-risk definition (grade E–G, or PTI > 15%, or delinquent): 1 LOW, 2 MEDIUM, 3 HIGH, 4 HIGH, 5 HIGH.
- ✅ Handled both test cases: Borrower 3 (delinquent → HIGH) and Borrower 4 (high income, grade E → HIGH).
- ✅ Used only the supplied benchmarks; no invented figures or currency errors.
- ✅ The overall pattern is correct: no borrower exceeds 15% PTI, so every HIGH rating came from grade or delinquency.
- ⚠️ Minor assumption: "owning outright", where the data only says OWN.

## Conclusion
v1 gave fluent but unreliable explanations: it used the wrong currency (£), invented loan amounts that aren't in the data, contradicted itself on which borrower had the lowest PTI, and had no consistent risk scale. Adding portfolio benchmarks in v2 grounded the explanations in real numbers (all ratios checked against SQL), but the £ amounts and the PTI error remained, and without a rule it under-rated the delinquent Borrower 3. v3 added a role, explicit rating rules, a "use only these numbers" constraint and a fixed table format. It rated all five borrowers correctly, including the two cases that test the rules (Borrower 3 delinquent; Borrower 4 high income but grade E), and introduced no new figures.

**Lesson:** context improves accuracy, but explicit rules and output constraints are what make the answers consistent and checkable.
