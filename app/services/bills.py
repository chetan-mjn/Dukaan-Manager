from decimal import Decimal
from html import escape
from io import BytesIO

from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import (
    Paragraph,
    SimpleDocTemplate,
    Spacer,
    Table,
    TableStyle
)

from app.models import SaleParent, Shop


def _pdf_text(value: object | None) -> str:
    if value is None:
        return "-"
    return escape(str(value).encode("latin-1", "replace").decode("latin-1"))


def render_sale_bill(sale: SaleParent, shop: Shop) -> bytes:
    output = BytesIO()
    document = SimpleDocTemplate(
        output,
        pagesize=A4,
        rightMargin=16 * mm,
        leftMargin=16 * mm,
        topMargin=16 * mm,
        bottomMargin=16 * mm,
        title=f"Invoice {sale.bill_number}"
    )
    styles = getSampleStyleSheet()
    story = [
        Paragraph(_pdf_text(shop.name), styles["Title"]),
        Paragraph(_pdf_text(shop.address), styles["Normal"])
    ]
    if shop.phone:
        story.append(Paragraph(f"Phone: {_pdf_text(shop.phone)}", styles["Normal"]))
    if shop.gstin:
        story.append(Paragraph(f"GSTIN: {_pdf_text(shop.gstin)}", styles["Normal"]))
    story.extend([
        Spacer(1, 8 * mm),
        Paragraph(f"Invoice: {_pdf_text(sale.bill_number)}", styles["Heading2"]),
        Paragraph(
            f"Date: {_pdf_text(sale.sale_date)}",
            styles["Normal"]
        ),
        Paragraph(f"Customer: {_pdf_text(sale.customer)}", styles["Normal"]),
        Spacer(1, 5 * mm)
    ])

    data = [["Product", "Qty", "Rate", "Discount", "Tax", "Amount"]]
    for line in sale.children:
        if line.cancelled_at is not None:
            continue
        data.append([
            _pdf_text(line.product_name or f"Product {line.product_id}"),
            _pdf_text(line.sale_qty),
            _pdf_text(line.sale_rate),
            _pdf_text(line.discount_amount),
            _pdf_text(line.tax_amount),
            _pdf_text(line.sale_amt)
        ])
    if len(data) == 1:
        data.append(["No line items", "", "", "", "", ""])
    table = Table(data, repeatRows=1, colWidths=[60 * mm, 18 * mm, 22 * mm, 23 * mm, 20 * mm, 25 * mm])
    table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#E8EDF2")),
        ("TEXTCOLOR", (0, 0), (-1, 0), colors.HexColor("#17212B")),
        ("GRID", (0, 0), (-1, -1), 0.35, colors.HexColor("#AAB4BF")),
        ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
        ("FONTSIZE", (0, 0), (-1, -1), 8),
        ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
        ("ALIGN", (1, 1), (-1, -1), "RIGHT"),
        ("LEFTPADDING", (0, 0), (-1, -1), 5),
        ("RIGHTPADDING", (0, 0), (-1, -1), 5),
        ("TOPPADDING", (0, 0), (-1, -1), 6),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 6)
    ]))
    story.extend([
        table,
        Spacer(1, 6 * mm),
        Paragraph(
            f"Total: {sale.total or Decimal('0.00'):.2f}",
            styles["Heading2"]
        ),
        Paragraph(
            f"Received: {sale.amount_received:.2f}",
            styles["Normal"]
        ),
        Paragraph(
            f"Balance due: {sale.balance_due:.2f}",
            styles["Normal"]
        )
    ])
    document.build(story)
    return output.getvalue()
