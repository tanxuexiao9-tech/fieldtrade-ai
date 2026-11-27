#!/usr/bin/env python3
"""
智维贸通 - 备件清关合规校验与英文商业发票生成脚本 (fieldtrade-customs-packager)
"""
import argparse
import datetime
import json
import os

SPARE_PARTS = {
    "SP-AC-SAMPL-01": ("AC Grid Voltage Sampling PCB Assembly", "8504.9090", 0.35, 48.0, False, False, "CE EMC / RoHS 2.0", "FCC Part 15B", 0.0, 0.0, "Free of Charge Warranty Replacement Part - Value for Customs Purposes Only"),
    "SP-DC-BUSCAP-04": ("DC-Link Aluminum Electrolytic Capacitor Module", "8532.2200", 1.25, 95.0, False, False, "CE LVD / RoHS 2.0", "UL 810 Component", 0.0, 0.0, "Free of Charge Warranty Replacement Part - Value for Customs Purposes Only"),
    "SP-IGBT-MOD-07": ("Three-Phase IGBT Power Transistor Module", "8541.2900", 0.68, 145.0, False, False, "CE RoHS 2.0 / REACH", "Civilian PV Component Statement", 0.0, 0.0, "Free of Charge Warranty Replacement Part - Value for Customs Purposes Only"),
    "SP-ISO-SENS-12": ("PV String Insulation Resistance Detection Board", "9030.3390", 0.28, 62.0, False, False, "CE EMC / LVD / RoHS", "FCC Part 15B", 0.0, 0.0, "Free of Charge Warranty Replacement Part - Value for Customs Purposes Only"),
    "SP-RCD-SENS-15": ("Residual Current (RCD) Leakage Sensor", "9030.3390", 0.22, 54.0, False, False, "CE EMC / IEC 62109-2", "UL 1741 Safety Sensor", 0.0, 0.0, "Free of Charge Warranty Replacement Part - Value for Customs Purposes Only"),
    "SP-BMS-COMM-19": ("BMS Isolated CAN/RS485 Comm Board (with RTC Coin Cell)", "8537.1098", 0.31, 68.0, True, False, "ALERT: Contains Lithium Coin Cell - Attach UN38.3 + MSDS + IATA PI970", "ALERT: Contains Lithium Coin Cell - IATA PI970 Sec II + UN38.3", 2.1, 2.7, "Free of Charge Warranty Replacement - Contains Lithium Button Cell (UN3481 PI970)"),
    "SP-FAN-IP65-22": ("IP65 Brushless DC Cooling Fan Assembly (24V)", "8414.5925", 0.55, 32.0, False, False, "CE EMC / ErP / RoHS", "UL 507 Fan Component", 2.3, 2.3, "Free of Charge Warranty Replacement Part - Value for Customs Purposes Only"),
    "SP-WIFI-DONG-26": ("Wi-Fi and 4G LTE Wireless Data Logger Dongle", "8517.6200", 0.14, 42.0, False, True, "ALERT: Wireless RF - Attach CE RED (2014/53/EU) DoC", "ALERT: Wireless RF - Declare FCC ID & Part 15C/22/24", 0.0, 0.0, "Free of Charge Warranty Replacement - Wireless Logger with CE RED / FCC ID"),
    "SP-AC-RELAY-31": ("AC Grid-Tie Main Relay Driver PCB Assembly", "8536.4900", 0.49, 76.0, False, False, "CE LVD / VDE 0126", "UL 508 Relay Assembly", 2.3, 2.7, "Free of Charge Warranty Replacement Part - Value for Customs Purposes Only"),
    "SP-SPD-TYPE2-38": ("Type II DC/AC Surge Protection Device Cartridge", "8536.3000", 0.42, 58.0, False, False, "CE LVD / EN 50539-11", "UL 1449 Type 2 SPD", 2.3, 2.7, "Free of Charge Warranty Replacement Part - Value for Customs Purposes Only"),
}


def render_pdf(out_pdf: str, inv_no: str, date_str: str, customer: str, dest: str, incoterm: str, sku: str, part: tuple, duty_usd: float):
    from reportlab.lib.pagesizes import A4
    from reportlab.lib import colors
    from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle
    from reportlab.lib.styles import getSampleStyleSheet

    doc = SimpleDocTemplate(out_pdf, pagesize=A4, leftMargin=40, rightMargin=40, topMargin=40, bottomMargin=40)
    styles = getSampleStyleSheet()
    name_en, hs, weight, val, bat, rf, eu_req, us_req, _, _, clause = part
    tbt_req = eu_req if dest == "EU" else us_req

    elems = [
        Paragraph("<b>COMMERCIAL INVOICE (WARRANTY REPLACEMENT)</b>", styles["Title"]),
        Spacer(1, 10),
        Paragraph(f"<b>Invoice No:</b> {inv_no} &nbsp;&nbsp;&nbsp; <b>Date:</b> {date_str}", styles["Normal"]),
        Paragraph(f"<b>Shipper:</b> FieldTrade Smart Energy Equipment Co., Ltd. (China)", styles["Normal"]),
        Paragraph(f"<b>Consignee:</b> {customer} ({dest})", styles["Normal"]),
        Paragraph(f"<b>Incoterm:</b> {incoterm} &nbsp;&nbsp;&nbsp; <b>Country of Origin:</b> China", styles["Normal"]),
        Spacer(1, 14),
    ]
    data = [
        ["SKU", "Description of Goods", "HS Code", "Qty", "Gross Wt(kg)", "Customs Value(USD)"],
        [sku, name_en, hs, "1", f"{weight:.2f}", f"${val:.2f}"],
    ]
    tbl = Table(data, colWidths=[85, 190, 68, 32, 65, 75])
    tbl.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#1E3A5F")),
        ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
        ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
        ("FONTSIZE", (0, 0), (-1, -1), 9),
        ("GRID", (0, 0), (-1, -1), 0.5, colors.grey),
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ("PADDING", (0, 0), (-1, -1), 6),
    ]))
    elems.extend([
        tbl,
        Spacer(1, 14),
        Paragraph(f"<b>Estimated Import Duty ({dest}):</b> ${duty_usd:.2f} USD", styles["Normal"]),
        Paragraph(f"<b>TBT Compliance Checklist:</b> {tbt_req}", styles["Normal"]),
        Spacer(1, 8),
        Paragraph(f"<b>Customs Declaration:</b> {clause}", styles["Normal"]),
    ])
    doc.build(elems)


def main():
    parser = argparse.ArgumentParser(description="备件清关校验与商业发票生成")
    parser.add_argument("--sku", required=True)
    parser.add_argument("--dest", choices=["EU", "US"], default="EU")
    parser.add_argument("--incoterm", choices=["DAP", "DDP", "FOB"], default="DDP")
    parser.add_argument("--customer", default="SolarTech GmbH (Munich)")
    parser.add_argument("--out-dir", default=".")
    args = parser.parse_args()

    part = SPARE_PARTS.get(args.sku)
    if not part:
        print(json.dumps({"error": f"Unknown SKU: {args.sku}"}, ensure_ascii=False))
        return

    name_en, hs, weight, val, bat, rf, eu_req, us_req, eu_rate, us_rate, clause = part
    rate = eu_rate if args.dest == "EU" else us_rate
    duty_usd = round(val * (rate / 100.0), 2)
    date_str = datetime.date.today().strftime("%Y-%m-%d")
    inv_no = f"CI-{args.dest}-{date_str.replace('-', '')}-{args.sku.split('-')[-1]}"

    os.makedirs(args.out_dir, exist_ok=True)
    out_pdf = os.path.abspath(os.path.join(args.out_dir, f"{inv_no}.pdf"))
    try:
        render_pdf(out_pdf, inv_no, date_str, args.customer, args.dest, args.incoterm, args.sku, part, duty_usd)
        generated_file = out_pdf
    except ImportError:
        out_html = os.path.abspath(os.path.join(args.out_dir, f"{inv_no}.html"))
        with open(out_html, "w", encoding="utf-8") as f:
            f.write(f"<h2>COMMERCIAL INVOICE {inv_no}</h2><p>Consignee: {args.customer} ({args.dest})</p><p>SKU: {args.sku} | {name_en} | HS: {hs} | Value: ${val:.2f}</p><p>{clause}</p>")
        generated_file = out_html

    res = {
        "invoice_no": inv_no,
        "sku": args.sku,
        "part_name_en": name_en,
        "hs_code": hs,
        "dest_country": args.dest,
        "incoterm": args.incoterm,
        "declared_value_usd": val,
        "duty_rate_pct": rate,
        "estimated_duty_usd": duty_usd,
        "contains_battery": bat,
        "has_rf_wireless": rf,
        "tbt_requirements": eu_req if args.dest == "EU" else us_req,
        "warranty_clause": clause,
        "invoice_file": generated_file,
    }
    print(json.dumps(res, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
