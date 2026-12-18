# Reflection: using Gen AI in the credit risk analysis

Using AI sped up three parts of this project: explaining borrower risk in plain English, drafting SQL, and turning results into a short summary for leadership. In every task, though, the output only became trustworthy after I checked it against my own SQL and Python results.

The biggest lesson came from A1. My first, basic prompt produced fluent explanations that looked convincing but contained real errors: it used pounds instead of dollars, invented loan amounts that were not in the data, and contradicted itself about which borrower had the lowest PTI. Adding portfolio benchmarks (v2) grounded the answers in real numbers. Explicit rating rules, a "use only these numbers" instruction and a fixed table format (v3) produced five correct ratings, including the two cases designed to test the rules. Context improved accuracy, but clear constraints made the output consistent and checkable.

In A2, the AI wrote the correct logic for all three questions but guessed the schema. One query used the wrong table name and assumed `home_ownership` was in the loan table, so it would have failed without a JOIN. I only trusted the results once they matched my earlier totals (94,224 resolved loans, 17,863 bad loans) and the term and home-ownership rates.

A3 and Option 2 showed a subtler risk. In Option 2 every number the AI quoted was correct, but it linked them wrongly: it used California's total flagged amount ($71.7M) to justify collections, when only $14.3M is delinquent. I now check the reasoning between numbers, not just the numbers themselves.

On data privacy, I sent only anonymised Borrower 1–5 records and aggregated tables, never `customer_id`. I did accidentally upload the watchlist file once; it was not opened or used, and I now share only aggregated outputs such as `risk_summary.txt`.

Next time, I would give the AI the full schema up front and build fact-checking into every prompt from the start.
