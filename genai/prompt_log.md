# Prompt log

Data rule: no raw customer rows or `customer_id` values were sent to any AI tool. Only anonymised samples (Borrower 1 to 5) and aggregated tables were used, and every number returned was checked against SQL or EDA results.

| # | Date | Tool | Task | Version | Change made | Issues found | Verified against |
|---|---|---|---|---|---|---|---|
| 1 | 17 Dec 2026 | [tool] | A1 risk explainer | v1 | Data only | £ currency, invented loan amounts, PTI contradiction, no rating scale | SQL Q2 (grade rates) |
| 2 | 17 Dec 2026 | [tool] | A1 risk explainer | v2 | + role and portfolio benchmarks | £ and loan amounts remain, PTI error repeated, delinquency not flagged | SQL Q2, Q4; Python term rates |
| 3 | 17 Dec 2026 | [tool] | A1 risk explainer | v3 | + rating rules, "only these numbers", table format, word limit | Minor assumption ("outright"); all 5 ratings correct | SQL Q2, Q4; high-risk definition |
| 4 | 17 Dec 2026 | [tool] | A2 Q1 bad-loan rate by grade | v1 | Definitions + question | Guessed table name (flagged "CHECK"); logic correct, ran unchanged | SQL Q2; totals 94,224 / 17,863 |
| 5 | 17 Dec 2026 | [tool] | A2 Q2 top 5 states by amount at risk | v1 | Definitions + question | Guessed 3 column/table names; logic correct, ran unchanged | Portfolio total $93.4M; Power BI CA tooltip |
| 6 | 17 Dec 2026 | [tool] | A2 Q3 bad-loan rate by term × home ownership | v1 | Definitions + question | Wrong table (`loans`); assumed home_ownership in loan table, so a JOIN to customer was needed; filtered ANY/OTHER/NONE | Roll-up matches term 15.0/31.4 and home 16.3/19.4/22.3 |
| 7 | 17 Dec 2026 | [tool] | A3 CRO summary | v1 | Closed fact list, "use only these numbers", 150 ± 10 words, 3 paragraphs | All 15 figures correct, 155 words; 2 wording issues ("even though" implied rate prevents default; debt-consolidation pricing claim unsupported), edited by hand | SQL Q2, Q10; Python term; A2 Q3; Power BI cards |
| 8 | 17 Dec 2026 | [tool] | Option 2: response to risk_summary.txt | v1 | Aggregated summary only, "use only numbers in the summary", 200-word limit | All figures copied correctly; used CA total flagged $71.7M to justify collections (delinquent CA is $14.3M); wrongly said no urgency ranking (the AI didn't see the priority score); 213 words | risk_summary.txt; A2 Q2; SQL Q10 |
