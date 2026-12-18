# Option 2: Automated risk alert (`risk_alert.py`)

## What the script does
`risk_alert.py` reads the cleaned loan data (`loans_clean.csv` from the Python EDA) and flags **open** loans as high-risk using the project-wide rule:

> grade E, F or G **OR** payment-to-income (PTI = installment × 12 ÷ annual income) > 15% **OR** delinquent (In Grace Period, Late 16–30, Late 31–120)

It writes three outputs to `output/`:

| File | Content | Shared with AI? |
|---|---|---|
| `high_risk_watchlist.csv` | One row per flagged open loan, with the reason(s) and a priority score (delinquent = 3, grade E–G = 2, PTI > 15% = 1), sorted by priority then amount | **No.** Contains `customer_id`; internal use only |
| `risk_summary.txt` | Aggregated totals only: portfolio, flags by reason, by grade, top 5 states, plus validation checks | Yes |
| `risk_by_state.png` | Flagged funded amount and loan count, top 15 states | Yes (aggregated) |

The script validates itself against the project checkpoints: total loans = 270,299 ✅ PASS, delinquent loans = 5,614 ✅ PASS.

## Output summary (`risk_summary.txt`)
- **27,399 open loans flagged** (15.6% of 176,075 open loans), **$561.8M** funded
- Reasons (a loan can have more than one): PTI > 15% **15,733** · grade E–G **9,058** · delinquent **5,614**
- By grade: A 2,718 ($67.4M) · B 4,708 ($104.7M) · C 6,264 ($132.5M) · D 4,651 ($96.5M) · E 6,763 ($116.8M) · F 1,760 ($33.4M) · G 535 ($10.5M)
- Top states: CA $71.7M · TX $47.6M · NY $45.1M · FL $44.2M · IL $22.3M

**Internal consistency checks:** grade rows sum to 27,399 loans and $561.8M ✅; E + F + G = 9,058, matching the grade-reason count ✅; delinquent count and $93.4M match SQL Q10 and Power BI ✅.

## Prompt sent to the AI
```
You are a credit risk analyst. Below is an automated risk alert summary for a consumer loan portfolio (aggregated figures only).
Write a short response for the risk team (max 200 words):
1. The 3 most important findings
2. Which accounts to act on first, and why
3. One limitation of this alert rule
Use only numbers that appear in the summary.

[contents of risk_summary.txt]
```

## AI response
> **1. Key findings**
> - 27,399 open loans are flagged as high risk. That is 15.6% of open loans and $561.8M of funded lending.
> - Affordability is the biggest trigger. 15,733 loans have PTI above 15%, more than are flagged for grade E–G (9,058) or for being delinquent (5,614).
> - The risk isn't only in low grades. Grade C has the most flagged money ($132.5M), more than grade E ($116.8M). Grade C loans can only be flagged for high PTI or delinquency, so these are well-rated borrowers who are stretched or already behind on payments.
>
> **2. Act first on the 5,614 delinquent loans ($93.4M at risk)**
> These borrowers are already missing payments, so they are the closest to becoming losses, and 19.0% of resolved loans in this portfolio have already gone bad. Start collections in California, which has the most flagged money ($71.7M), then Texas and New York. After that, review loans with more than one flag, such as grade E–G combined with PTI above 15%.
>
> **3. Limitation**
> The rule is all-or-nothing. A loan that is paid up but has PTI just over 15% gets the same flag as a loan already behind on payments, and every stage of delinquency counts equally. The watchlist shows who is risky, but it doesn't rank how urgent each loan is.

## Fact-check

| Claim | Check | Result |
|---|---|---|
| 27,399 flagged, 15.6%, $561.8M | risk_summary.txt | ✅ |
| PTI 15,733 > grade 9,058 > delinquent 5,614 | risk_summary.txt | ✅ |
| Grade C has the most flagged money ($132.5M > E $116.8M) | risk_summary.txt, by grade | ✅ |
| Grade C can only be flagged via PTI or delinquency | Follows from the rule | ✅ correct reasoning |
| 5,614 delinquent, $93.4M at risk | SQL Q10, Power BI | ✅ |
| 19.0% of resolved loans went bad | SQL | ✅ number correct, but weak as a reason: it is the portfolio-wide rate, not evidence about delinquent loans |
| "Start collections in California … $71.7M" | $71.7M is **all** flagged CA loans (mostly PTI/grade), not delinquent ones. CA's delinquent amount is **$14.3M** (A2 Q2) | ❌ **mixed up two measures**: recommends collections using the wrong figure. CA is still first, but by delinquent amount the order is CA $14.3M, **NY $8.4M, then TX $7.5M**, not "Texas and New York" |
| "doesn't rank how urgent each loan is" | The watchlist **does** have a priority score, but the AI only saw the summary, not the script | ⚠️ wrong about the actual tool, caused by the limited context given |
| "every stage of delinquency counts equally" | True: all delinquency stages score 3 | ✅ valid limitation |
| Max 200 words | 213 words | ⚠️ slightly over the limit |

## Assessment
All the figures the AI quoted were copied correctly, and its main insight (grade C carries the most flagged money because PTI catches stretched borrowers whom the grade rates well) is genuinely useful. However, it **attached a correct number to the wrong conclusion**: it used CA's total flagged amount ($71.7M) to justify where to start *collections*, when only $14.3M of that is delinquent. It also claimed the watchlist has no urgency ranking, because it had not been shown the priority score. This shows the main risk of AI summaries: the numbers can be right while the reasoning that links them is wrong, so the logic needs checking as well as the figures.

## Improvement made from the AI's valid point
The AI correctly noted that all delinquency stages score the same. A next version of the script could weight **Late (31–120 days)** above **In Grace Period**, because 56.6% of the at-risk money ($52.8M) is already 31–120 days late (SQL Q10).
