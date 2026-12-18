# A3: 150-word summary for the Chief Risk Officer

## Method
The AI was given only an aggregated fact list (no customer-level data), told to use no other numbers, and asked for exactly 150 words (±10) in three paragraphs: portfolio health, risk drivers and actions. Every number in the output was then checked against the SQL and Python results.

## AI output (original, 155 words)
> Between 2012 and 2019 we issued 270,299 loans worth $4.17bn, and at 31 December 2019, 63.1% were still current. Of loans that have finished, 19.0% went bad, and charged-off exposure stands at $279.5M. A further 5,614 loans (3.2% of open loans) are delinquent, putting $93.4M at risk, of which $52.8M (56.6%) is already 31–120 days late.
>
> Grade is the clearest driver: bad-loan rates climb from 5.8% at grade A to 48.1% at grade G, even though grade G borrowers pay an average rate of 28.4%. Term matters too, with 60-month loans going bad at 31.4% against 15.0% for 36-month loans. Combining factors widens the gap: renters on 60-month loans reach 39.9%, versus 12.1% for mortgage holders on 36-month loans.
>
> We recommend tightening approval for grades E to G, limiting 60-month terms for renters, prioritising collections on the $52.8M seriously late, and reviewing whether debt consolidation, at 60% of lending ($2.49bn), is priced for its risk.

## Fact-check

| Figure in summary | Source | Correct? |
|---|---|---|
| 270,299 loans | SQL row count / Power BI card | ✅ |
| $4.17bn funded | SQL / Power BI card | ✅ |
| 63.1% still current | 170,461 ÷ 270,299 = 63.06% | ✅ |
| 19.0% of finished loans went bad | 17,863 ÷ 94,224 | ✅ |
| $279.5M charged-off exposure | Power BI, NPL amount by status | ✅ (labelled "exposure", correctly not called "losses") |
| 5,614 delinquent loans | SQL / Power BI card | ✅ |
| 3.2% of open loans | 5,614 ÷ 176,075 = 3.19% | ✅ |
| $93.4M at risk | SQL Q10 / Power BI card | ✅ (correctly called "at risk", not "lost") |
| $52.8M (56.6%) 31–120 days late | SQL Q10 | ✅ |
| Grade A 5.8% → grade G 48.1% | SQL Q2; A2 Q1 | ✅ |
| Grade G average rate 28.4% | SQL Q2 (28.39%) | ✅ |
| 60-month 31.4% vs 36-month 15.0% | Python EDA; A2 Q3 roll-up | ✅ |
| Renters 60-month 39.9% vs mortgage 36-month 12.1% | A2 Q3 | ✅ |
| Debt consolidation 60% of lending ($2.49bn) | Power BI: $2,494.3M ÷ $4.17bn = 59.8% | ✅ |
| Word count | 155 | ✅ within 140–160 |

**Result:** every number is correct, and none was invented. This is a clear improvement on A1 v1, and the result of giving the AI a closed fact list with a "use only these numbers" rule.

## Issues found (wording, not numbers)
1. **"even though grade G borrowers pay an average rate of 28.4%"** suggests that a higher interest rate should prevent defaults. The interest rate is the price of risk, not a protection against it. Changed to the neutral "while".
2. **"reviewing whether debt consolidation … is priced for its risk"** is not supported by the facts given: no bad-loan rate for debt consolidation was in the list. The supported point is concentration (60% of lending in one purpose). Reworded to "reviewing concentration limits".

## Final version (153 words)
> Between 2012 and 2019 we issued 270,299 loans worth $4.17bn, and at 31 December 2019, 63.1% were still current. Of loans that have finished, 19.0% went bad, and charged-off exposure stands at $279.5M. A further 5,614 loans (3.2% of open loans) are delinquent, putting $93.4M at risk, of which $52.8M (56.6%) is already 31–120 days late.
>
> Grade is the clearest driver: bad-loan rates climb from 5.8% at grade A to 48.1% at grade G, while grade G borrowers pay an average rate of 28.4%. Term matters too, with 60-month loans going bad at 31.4% against 15.0% for 36-month loans. Combining factors widens the gap: renters on 60-month loans reach 39.9%, versus 12.1% for mortgage holders on 36-month loans.
>
> We recommend tightening approval for grades E to G, limiting 60-month terms for renters, prioritising collections on the $52.8M seriously late, and reviewing concentration limits for debt consolidation, which makes up 60% of lending ($2.49bn).
