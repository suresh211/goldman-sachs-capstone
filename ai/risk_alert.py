"""
risk_alert.py - Goldman Sachs consumer loan portfolio risk alert

Reads the cleaned loan data, flags high-risk OPEN loans and writes:
  1. high_risk_watchlist.csv  - one row per high-risk open loan (internal use only)
  2. risk_summary.txt         - aggregated summary, safe to share with an AI tool
  3. risk_by_state.png        - high-risk loans and amount at risk by state

High-risk rule (same as SQL, Power BI and Gen AI A1):
  grade E, F or G  OR  PTI > 15%  OR  delinquent (In Grace Period / Late)

Run:  python risk_alert.py
"""

from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

# ---------------------------------------------------------------
# 1. Settings - change these names if your columns differ
# ---------------------------------------------------------------
INPUT_FILE = Path("../python/loans_clean.csv")   # output of the EDA notebook
OUTPUT_DIR = Path("output")

COL = {
    "id": "customer_id",
    "grade": "grade",
    "status": "loan_status",
    "funded": "funded_amount",
    "installment": "installment",
    "income": "annual_inc",
    "state": "state",
    "term": "term",
    "rate": "int_rate",
}

HIGH_RISK_GRADES = ["E", "F", "G"]
PTI_LIMIT = 0.15
DELINQUENT = ["In Grace Period", "Late (16-30 days)", "Late (31-120 days)"]
CLOSED = ["Fully Paid", "Charged Off", "Default"]

# Checkpoints from the SQL and EDA work, used to validate the run
EXPECTED_LOANS = 270_299
EXPECTED_DELINQUENT = 5_614


def load_data(path: Path) -> pd.DataFrame:
    df = pd.read_csv(path)
    missing = [c for c in COL.values() if c not in df.columns]
    if missing:
        raise SystemExit(f"Missing columns {missing}. Edit COL at the top of the script.")
    df[COL["status"]] = df[COL["status"]].str.strip()
    df[COL["grade"]] = df[COL["grade"]].str.strip().str.upper()
    return df


def add_flags(df: pd.DataFrame) -> pd.DataFrame:
    df = df.copy()
    df["pti"] = (df[COL["installment"]] * 12) / df[COL["income"]].where(df[COL["income"]] > 0)
    df["flag_grade"] = df[COL["grade"]].isin(HIGH_RISK_GRADES)
    df["flag_pti"] = df["pti"] > PTI_LIMIT
    df["flag_delinquent"] = df[COL["status"]].isin(DELINQUENT)
    df["is_high_risk"] = df["flag_grade"] | df["flag_pti"] | df["flag_delinquent"]
    df["is_open"] = ~df[COL["status"]].isin(CLOSED)

    def reason(row):
        r = []
        if row["flag_delinquent"]:
            r.append(f"Delinquent ({row[COL['status']]})")
        if row["flag_grade"]:
            r.append(f"Grade {row[COL['grade']]}")
        if row["flag_pti"]:
            r.append(f"PTI {row['pti']:.1%}")
        return "; ".join(r)

    df["risk_reason"] = df.apply(reason, axis=1)
    # Priority: delinquent first (money already slipping), then grade, then PTI
    df["priority"] = df["flag_delinquent"] * 3 + df["flag_grade"] * 2 + df["flag_pti"] * 1
    return df


def build_watchlist(df: pd.DataFrame) -> pd.DataFrame:
    watch = df[df["is_open"] & df["is_high_risk"]].copy()
    cols = [COL["id"], COL["grade"], COL["term"], COL["rate"], COL["status"],
            COL["state"], COL["funded"], "pti", "risk_reason", "priority"]
    watch = watch[cols].sort_values(["priority", COL["funded"]], ascending=[False, False])
    watch["pti"] = watch["pti"].round(3)
    return watch


def write_summary(df: pd.DataFrame, watch: pd.DataFrame, path: Path) -> str:
    open_loans = df[df["is_open"]]
    resolved = df[df[COL["status"]].isin(CLOSED)]
    bad = resolved[COL["status"]].isin(["Charged Off", "Default"])
    delinquent = df[df["flag_delinquent"]]

    by_reason = {
        "Delinquent": int(watch["risk_reason"].str.contains("Delinquent").sum()),
        "Grade E-G": int(watch["risk_reason"].str.contains("Grade").sum()),
        "PTI > 15%": int(watch["risk_reason"].str.contains("PTI").sum()),
    }
    by_grade = (watch.groupby(COL["grade"])[COL["funded"]]
                .agg(["count", "sum"]).rename(columns={"count": "loans", "sum": "funded"}))
    top_states = (watch.groupby(COL["state"])[COL["funded"]].sum()
                  .sort_values(ascending=False).head(5))

    lines = [
        "GOLDMAN SACHS CONSUMER LOANS - RISK ALERT SUMMARY",
        "Aggregated figures only. No customer-level data.",
        "",
        "PORTFOLIO",
        f"  Total loans:                 {len(df):,}",
        f"  Open loans:                  {len(open_loans):,}",
        f"  Bad-loan rate (resolved):    {bad.mean():.1%}",
        f"  Delinquent loans:            {len(delinquent):,}",
        f"  Amount at risk (delinquent): ${delinquent[COL['funded']].sum()/1e6:,.1f}M",
        "",
        "HIGH-RISK OPEN LOANS (watchlist)",
        f"  Loans flagged:               {len(watch):,} ({len(watch)/len(open_loans):.1%} of open loans)",
        f"  Funded amount flagged:       ${watch[COL['funded']].sum()/1e6:,.1f}M",
        "  Reason (a loan can have more than one):",
    ]
    lines += [f"    {k:<12} {v:,}" for k, v in by_reason.items()]
    lines += ["", "  Flagged loans by grade:"]
    lines += [f"    {g}: {int(r.loans):,} loans, ${r.funded/1e6:,.1f}M" for g, r in by_grade.iterrows()]
    lines += ["", "  Top 5 states by flagged funded amount:"]
    lines += [f"    {s}: ${v/1e6:,.1f}M" for s, v in top_states.items()]
    lines += [
        "",
        "CHECKS",
        f"  Total loans = {EXPECTED_LOANS:,}?      {'PASS' if len(df) == EXPECTED_LOANS else 'FAIL'}",
        f"  Delinquent  = {EXPECTED_DELINQUENT:,}?        {'PASS' if len(delinquent) == EXPECTED_DELINQUENT else 'FAIL'}",
    ]
    text = "\n".join(lines)
    path.write_text(text, encoding="utf-8")
    return text


def plot_states(watch: pd.DataFrame, path: Path) -> None:
    by_state = (watch.groupby(COL["state"])
                .agg(loans=(COL["funded"], "size"), funded=(COL["funded"], "sum"))
                .sort_values("funded", ascending=False).head(15))
    fig, ax = plt.subplots(figsize=(10, 6))
    ax.barh(by_state.index[::-1], by_state["funded"][::-1] / 1e6, color="#1C3D61")
    for i, (val, n) in enumerate(zip(by_state["funded"][::-1] / 1e6, by_state["loans"][::-1])):
        ax.text(val, i, f"  ${val:,.1f}M ({n:,} loans)", va="center", fontsize=9)
    ax.set_title("High-risk open loans: funded amount by state (top 15)", fontsize=13, loc="left")
    ax.set_xlabel("Funded amount ($M)")
    ax.spines[["top", "right"]].set_visible(False)
    ax.set_xlim(0, by_state["funded"].max() / 1e6 * 1.3)
    fig.tight_layout()
    fig.savefig(path, dpi=150)
    plt.close(fig)


def main() -> None:
    OUTPUT_DIR.mkdir(exist_ok=True)
    df = add_flags(load_data(INPUT_FILE))
    watch = build_watchlist(df)

    watch.to_csv(OUTPUT_DIR / "high_risk_watchlist.csv", index=False)
    summary = write_summary(df, watch, OUTPUT_DIR / "risk_summary.txt")
    plot_states(watch, OUTPUT_DIR / "risk_by_state.png")

    print(summary)
    print(f"\nFiles written to {OUTPUT_DIR.resolve()}")


if __name__ == "__main__":
    main()
