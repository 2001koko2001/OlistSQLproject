from pathlib import Path
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import matplotlib.patches as patches

# Render "R$" literally instead of treating "$" pairs as math mode
plt.rcParams["text.parse_math"] = False

ROOT = Path(__file__).resolve().parent
EXP  = ROOT / "Exports"
OUT  = ROOT / "Assets" / "dashboard_preview.png"
OUT.parent.mkdir(exist_ok=True)

q1  = pd.read_csv(EXP / "q1_monthly_gmv.csv", encoding="utf-8-sig").rename(columns={"Delivered_orders": "delivered_orders", "Average_order_Value": "aov"})
q2a = pd.read_csv(EXP / "q2a_order_status_funnel.csv", encoding="utf-8-sig")
q3  = pd.read_csv(EXP / "q3_delay_vs_review.csv", encoding="utf-8-sig")
q4a = pd.read_csv(EXP / "q4a_retention_kpis.csv", encoding="utf-8-sig")
q4b = pd.read_csv(EXP / "q4b_customer_segments.csv", encoding="utf-8-sig")
q5a = pd.read_csv(EXP / "q5a_top_categories.csv", encoding="utf-8-sig")
q6  = pd.read_csv(EXP / "q6_seller_pareto.csv", encoding="utf-8-sig")
q7a = pd.read_csv(EXP / "q7a_payment_mix.csv", encoding="utf-8-sig")
q7b = pd.read_csv(EXP / "q7b_shipping_routes.csv", encoding="utf-8-sig")

delivered_orders = int(q1["delivered_orders"].sum())
total_orders     = int(q2a["order_count"].sum())
delivered_pct    = delivered_orders / total_orders * 100
prod_rev         = q1["product_revenue"].sum()
freight_rev      = q1["freight_revenue"].sum()
total_gmv        = q1["total_gmv"].sum()
aov              = total_gmv / delivered_orders
repeat_rate      = float(q4a["repeat_rate_pct"].iloc[0])
repeat_buyers    = int(q4a["repeat_customers"].iloc[0])
unique_buyers    = int(q4a["total_unique_customers"].iloc[0])
total_reviewed   = int(q3["reviewed_orders"].sum())
avg_stars        = (q3["reviewed_orders"] * q3["avg_score"]).sum() / total_reviewed
on_time_pct      = float(q3.loc[0, "share_of_orders_pct"])
late_rows        = q3[q3["sla_bucket"] != "1. On Time / Early"]
late_pct         = late_rows["share_of_orders_pct"].sum()
total_bad_est    = (q3["reviewed_orders"] * q3["pct_bad_reviews"] / 100).sum()
late_bad_share   = (late_rows["reviewed_orders"] * late_rows["pct_bad_reviews"] / 100).sum() / total_bad_est * 100
y2018            = q1[(q1["order_month"] >= "2018-01-01") & (q1["order_month"] <= "2018-08-01")]

trend = q1[q1["order_month"] >= "2017-01-01"].copy()
trend["label"] = pd.to_datetime(trend["order_month"]).dt.strftime("%b\n'%y")

fig = plt.figure(figsize=(16, 9.4), facecolor="#F1F5F9")

# Header bar
hdr = fig.add_axes([0, 0.90, 1, 0.10], facecolor="#0F172A")
hdr.set_xticks([]); hdr.set_yticks([])
for s in hdr.spines.values(): s.set_visible(False)
hdr.text(0.02, 0.62, "Olist Brazilian E-Commerce — Marketplace Performance Dashboard",
         color="white", fontsize=19, fontweight="bold", va="center")
hdr.text(0.02, 0.25, "SQL Server End-to-End Pipeline (raw → clean → gold)  |  Delivered Orders  |  Trend: Jan 2017 – Aug 2018",
         color="#CBD5E1", fontsize=10, va="center")
hdr.text(0.98, 0.50, "✓ QA PARITY: R$ 0.00 DIFF", color="#6EE7B7", fontsize=10,
         fontweight="bold", va="center", ha="right",
         bbox=dict(boxstyle="round,pad=0.5", facecolor="#064E3B", edgecolor="#10B981", lw=1.2))

# 6 KPI cards
kpis = [
    ("DELIVERED ORDERS", f"{delivered_orders:,}", f"{delivered_pct:.2f}% of {total_orders:,} total orders", "#2563EB"),
    ("DELIVERED GMV",    f"R$ {total_gmv/1e6:.2f}M", f"R$ {prod_rev/1e6:.2f}M prod + R$ {freight_rev/1e6:.2f}M freight", "#0D9488"),
    ("AVG ORDER VALUE",  f"R$ {aov:.2f}", f"2018 range: R$ {y2018['aov'].min():.0f} – R$ {y2018['aov'].max():.0f}", "#4F46E5"),
    ("TRUE REPEAT RATE", f"{repeat_rate:.2f}%", f"{repeat_buyers:,} / {unique_buyers:,} unique buyers", "#D97706"),
    ("AVG REVIEW SCORE", f"{avg_stars:.2f} ★", f"{total_reviewed:,} reviewed orders", "#16A34A"),
    ("ON-TIME DELIVERY", f"{on_time_pct:.2f}%", f"{late_pct:.2f}% late → ~{late_bad_share:.1f}% of 1–2★", "#DC2626"),
]
card_w, gap, x0 = 0.151, 0.011, 0.02
for i, (title, val, sub, accent) in enumerate(kpis):
    ax_k = fig.add_axes([x0 + i * (card_w + gap), 0.76, card_w, 0.115], facecolor="white")
    ax_k.set_xticks([]); ax_k.set_yticks([])
    for s in ax_k.spines.values():
        s.set_edgecolor("#CBD5E1"); s.set_linewidth(0.8)
    ax_k.add_patch(patches.Rectangle((0, 0.93), 1, 0.07, transform=ax_k.transAxes, color=accent))
    ax_k.text(0.08, 0.72, title, fontsize=8.3, fontweight="bold", color="#64748B")
    ax_k.text(0.08, 0.41, val, fontsize=19, fontweight="bold", color="#0F172A")
    ax_k.text(0.08, 0.15, sub, fontsize=7.6, color="#475569")

# Chart 1: Monthly GMV + Order Volume
ax1 = fig.add_axes([0.058, 0.43, 0.462, 0.25], facecolor="white")
x = np.arange(len(trend))
bar_colors = ["#F59E0B" if m == "2017-11-01" else "#3B82F6" for m in trend["order_month"]]
ax1.bar(x, trend["total_gmv"] / 1000, color=bar_colors, width=0.68, label="GMV (R$ K)", zorder=2)
ax1.set_ylabel("GMV (R$ Thousands)", color="#1D4ED8", fontsize=9, fontweight="bold")
ax1.set_xticks(x); ax1.set_xticklabels(trend["label"], fontsize=7.2)
ax1.set_ylim(0, 1480)
ax1.grid(axis="y", color="#E2E8F0", linestyle="--", linewidth=0.6, zorder=1)
ax1.spines["top"].set_visible(False)
ax1.set_title("Monthly Delivered GMV & Order Volume (Jan 2017 – Aug 2018)",
              loc="left", fontsize=11.2, fontweight="bold", color="#0F172A", pad=12)

ax1b = ax1.twinx()
ax1b.plot(x, trend["delivered_orders"], color="#0F172A", marker="o", markersize=3.8, lw=2, label="Delivered Orders", zorder=3)
ax1b.set_ylabel("Delivered Orders", color="#0F172A", fontsize=9, fontweight="bold")
ax1b.set_ylim(0, 10000)
ax1b.spines["top"].set_visible(False)

nov_idx = int(np.where(trend["order_month"].values == "2017-11-01")[0][0])
nov_gmv = trend.iloc[nov_idx]["total_gmv"] / 1000
ax1.annotate("Peak: Nov 2017 (Black Friday)\nR$ 1.15M | 7,289 orders",
             xy=(nov_idx, nov_gmv), xytext=(nov_idx - 3.1, 1280),
             fontsize=7.6, fontweight="bold", color="#92400E",
             bbox=dict(boxstyle="round,pad=0.35", facecolor="#FEF3C7", edgecolor="#F59E0B"),
             arrowprops=dict(arrowstyle="->", color="#D97706", lw=1.2))
l1, lb1 = ax1.get_legend_handles_labels()
l2, lb2 = ax1b.get_legend_handles_labels()
ax1.legend(l1 + l2, lb1 + lb2, loc="upper left", frameon=False, fontsize=7.8, ncol=2)

# Chart 2: Delivery Delay vs. Review Score & 1–2★ Rate
ax2 = fig.add_axes([0.655, 0.43, 0.292, 0.25], facecolor="white")
bx = np.arange(len(q3))
bars = ax2.bar(bx, q3["pct_bad_reviews"], color=["#0F766E", "#D97706", "#EA580C", "#B91C1C"],
               width=0.58, label="% 1–2★ Reviews", zorder=2)
ax2.set_ylim(0, 108)
ax2.set_ylabel("% 1–2★ Bad Reviews", color="#B91C1C", fontsize=9, fontweight="bold")
ax2.set_xticks(bx)
ax2.set_xticklabels([f"{s.split('. ', 1)[1]}\n(n={int(n):,})" for s, n in zip(q3["sla_bucket"], q3["reviewed_orders"])], fontsize=7.4)
ax2.grid(axis="y", color="#E2E8F0", linestyle="--", linewidth=0.6, zorder=1)
ax2.spines["top"].set_visible(False)
ax2.set_title("Delivery Delay vs. Review Score & 1–2★ Rate",
              loc="left", fontsize=11.2, fontweight="bold", color="#0F172A", pad=12)
for b in bars:
    ax2.text(b.get_x() + b.get_width()/2, b.get_height() + 2, f"{b.get_height():.1f}%",
             ha="center", fontsize=7.8, fontweight="bold", color="#0F172A")

ax2b = ax2.twinx()
ax2b.plot(bx, q3["avg_score"], color="#0F172A", marker="D", markersize=6,
          markerfacecolor="white", markeredgewidth=2, lw=2, label="Avg Stars (1–5)", zorder=3)
ax2b.set_ylim(0.5, 5.6)
ax2b.set_ylabel("Avg Score (★)", color="#0F172A", fontsize=9, fontweight="bold")
ax2b.spines["top"].set_visible(False)
for i, sc in enumerate(q3["avg_score"]):
    offset = 0.28 if i < 2 else -0.45
    ax2b.text(i, sc + offset, f"{sc:.2f}★", ha="center", fontsize=7.8, fontweight="bold",
              bbox=dict(boxstyle="round,pad=0.18", facecolor="white", edgecolor="#CBD5E1"))
l1, lb1 = ax2.get_legend_handles_labels()
l2, lb2 = ax2b.get_legend_handles_labels()
ax2.legend(l1 + l2, lb1 + lb2, loc="upper center", frameon=False, fontsize=7.8, ncol=2)

# Chart 3: Top 10 Categories
ax3 = fig.add_axes([0.125, 0.08, 0.225, 0.245], facecolor="white")
top10 = q5a.iloc[::-1].copy()
c_colors = ["#0F766E" if wf < 10 else ("#DC2626" if wf >= 20 else "#3B82F6") for wf in top10["weighted_freight_pct"]]
ax3.barh(range(len(top10)), top10["product_revenue"] / 1e6, color=c_colors, height=0.62, zorder=2)
ax3.set_yticks(range(len(top10)))
ax3.set_yticklabels([c.replace("_", " ").title() for c in top10["category_name_en"]], fontsize=7.9)
ax3.set_xlim(0, 1.90)
ax3.set_xlabel("Product Revenue (R$ Millions)", fontsize=8.3)
ax3.grid(axis="x", color="#E2E8F0", linestyle="--", linewidth=0.6, zorder=1)
ax3.spines["top"].set_visible(False); ax3.spines["right"].set_visible(False)
ax3.set_title("Top 10 Categories (Freight % in Label)", loc="left", fontsize=10.8, fontweight="bold", color="#0F172A", pad=10)
for i, (_, r) in enumerate(top10.iterrows()):
    ax3.text(r["product_revenue"]/1e6 + 0.03, i, f"R$ {r['product_revenue']/1e6:.2f}M ({r['weighted_freight_pct']:.1f}%)",
             va="center", fontsize=7.1, color="#1E293B",
             fontweight="bold" if r["weighted_freight_pct"] < 10 or r["weighted_freight_pct"] >= 20 else "normal")

# Chart 4: Customer Segments
ax4 = fig.add_axes([0.460, 0.08, 0.205, 0.245], facecolor="white")
seg = q4b.iloc[::-1].copy()
sy = np.arange(len(seg))
ax4.barh(sy + 0.17, seg["customer_share_pct"], height=0.32, color="#94A3B8", label="% of Buyers", zorder=2)
ax4.barh(sy - 0.17, seg["revenue_share_pct"], height=0.32, color="#2563EB", label="% of Revenue", zorder=2)
ax4.set_yticks(sy)
ax4.set_yticklabels([s.split(". ", 1)[1].replace(" (", "\n(") for s in seg["customer_segment"]], fontsize=7.7)
ax4.set_xlim(0, 82)
ax4.set_xlabel("Share (%)", fontsize=8.3)
ax4.grid(axis="x", color="#E2E8F0", linestyle="--", linewidth=0.6, zorder=1)
ax4.spines["top"].set_visible(False); ax4.spines["right"].set_visible(False)
ax4.set_title("Customer Segments: Buyers vs. Revenue", loc="left", fontsize=10.8, fontweight="bold", color="#0F172A", pad=10)
for i, (_, r) in enumerate(seg.iterrows()):
    ax4.text(r["customer_share_pct"] + 1.2, i + 0.17, f"{r['customer_share_pct']:.1f}%", va="center", fontsize=7.1, color="#475569")
    ax4.text(r["revenue_share_pct"] + 1.2, i - 0.17, f"{r['revenue_share_pct']:.1f}%", va="center", fontsize=7.1, color="#1D4ED8", fontweight="bold")
ax4.legend(loc="lower right", frameon=False, fontsize=7.5)

# Chart 5: Shipping, Sellers & Payment Mix
ax5 = fig.add_axes([0.735, 0.08, 0.240, 0.245], facecolor="white")
ax5.set_xlim(0, 100); ax5.set_ylim(0, 10)
ax5.set_xticks([]); ax5.set_yticks([])
for s in ax5.spines.values(): s.set_visible(False)
ax5.set_title("Shipping, Sellers & Payment Mix", loc="left", fontsize=10.8, fontweight="bold", color="#0F172A", pad=10)

ax5.text(2, 9.15, "Weighted Freight-to-Price %", fontsize=8.4, fontweight="bold", color="#0F172A")
cs = q7b[q7b["shipping_route_type"] == "Cross-State"].iloc[0]
ss = q7b[q7b["shipping_route_type"] == "Same State"].iloc[0]
ax5.barh(8.05, cs["weighted_freight_pct"] * 2.4, left=2, height=0.78, color="#DC2626")
ax5.text(2 + cs["weighted_freight_pct"] * 2.4 + 2, 8.05,
         f"Cross-State: {cs['weighted_freight_pct']:.2f}% (R$ {cs['avg_freight_brl']:.2f})", va="center", fontsize=7.1)
ax5.barh(6.9, ss["weighted_freight_pct"] * 2.4, left=2, height=0.78, color="#0F766E")
ax5.text(2 + ss["weighted_freight_pct"] * 2.4 + 2, 6.9,
         f"Same State: {ss['weighted_freight_pct']:.2f}% (R$ {ss['avg_freight_brl']:.2f})", va="center", fontsize=7.1)

top10_s, top20_s = float(q6.iloc[0]["share_of_revenue_pct"]), float(q6.iloc[1]["share_of_revenue_pct"])
next10_s, bot80_s = top20_s - top10_s, 100 - top20_s
bs = 0.96
ax5.text(2, 5.4, f"Seller Concentration (Top 20% = {int(q6.iloc[1]['seller_count'])} → {top20_s:.1f}%)",
         fontsize=8.3, fontweight="bold", color="#0F172A")
ax5.barh(4.3, top10_s * bs, left=2, height=0.98, color="#0F172A")
ax5.barh(4.3, next10_s * bs, left=2 + top10_s * bs, height=0.98, color="#2563EB")
ax5.barh(4.3, bot80_s * bs, left=2 + top20_s * bs, height=0.98, color="#94A3B8")
ax5.text(2 + top10_s * bs / 2, 4.3, f"Top 10%: {top10_s:.1f}%", ha="center", va="center", color="white", fontsize=7.1, fontweight="bold")
ax5.text(2 + (top10_s + next10_s / 2) * bs, 4.3, f"{next10_s:.1f}%", ha="center", va="center", color="white", fontsize=6.6)
ax5.text(2 + (top20_s + bot80_s / 2) * bs, 4.3, f"{bot80_s:.1f}%", ha="center", va="center", color="white", fontsize=6.6)

ax5.text(2, 2.75, f"Payment Mix (Total Paid: R$ {q7a['total_paid'].sum()/1e6:.2f}M)",
         fontsize=8.3, fontweight="bold", color="#0F172A")
pay_colors = {"credit_card": "#1D4ED8", "boleto": "#0F766E", "voucher": "#F59E0B", "debit_card": "#64748B"}
left, pay_sum = 2, q7a["payment_share_pct"].sum()
for _, r in q7a.iterrows():
    w = r["payment_share_pct"] / pay_sum * 96
    ax5.barh(1.65, w, left=left, height=0.98, color=pay_colors.get(r["payment_type"], "#64748B"))
    if r["payment_share_pct"] >= 15:
        lbl = f"Card: {r['payment_share_pct']:.1f}%" if r["payment_type"] == "credit_card" else f"Boleto\n{r['payment_share_pct']:.1f}%"
        ax5.text(left + w / 2, 1.65, lbl, ha="center", va="center", color="white", fontsize=7.0, fontweight="bold")
    left += w
ax5.text(2, 0.55, "Voucher: 2.2%  |  Debit: 1.4%  |  Card avg: 3.5× inst.", fontsize=7.1, color="#475569")

fig.text(0.02, 0.015, "Source: Kaggle Brazilian E-Commerce Dataset by Olist  •  Validated via 06_views_data_check.sql & 07_business_analysis.sql",
         fontsize=7.8, color="#64748B")
fig.text(0.98, 0.015, "OlistSQLproject  |  Portfolio Dashboard Preview", fontsize=7.8, color="#64748B", ha="right")

plt.savefig(OUT, dpi=180, facecolor=fig.get_facecolor())
print(f"Saved {OUT}")