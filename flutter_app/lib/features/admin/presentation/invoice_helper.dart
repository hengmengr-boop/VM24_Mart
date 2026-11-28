import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/core.dart';

class InvoiceHelper {
  InvoiceHelper._();

  static Future<Uint8List> generatePdf(Order order) async {
    final pdf = pw.Document();

    final subtotal = order.itemsPrice;
    final shipping = order.shippingPrice;
    final discount = 0.0;
    final grandTotal = order.totalPrice;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header Row: Business Info + INVOICE Badge
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'STORE MASTER',
                        style: pw.TextStyle(
                          fontSize: 24,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.indigo900,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text('E-Commerce & Digital Retail', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      pw.Text('Support: support@storemaster.com | +1 (800) 555-0199', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                    ],
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.indigo50,
                      borderRadius: pw.BorderRadius.circular(6),
                      border: pw.Border.all(color: PdfColors.indigo200),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text('INVOICE', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900)),
                        pw.SizedBox(height: 2),
                        pw.Text('INV-${order.orderNumber.replaceAll('#', '')}', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 20),
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 12),

              // Metadata & Customer Info
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Customer Info
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('BILLED TO / SHIPPING TO:', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700)),
                        pw.SizedBox(height: 4),
                        pw.Text(order.customerName ?? 'Customer', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                        if (order.customerEmail != null) pw.Text(order.customerEmail!, style: const pw.TextStyle(fontSize: 10)),
                        pw.SizedBox(height: 2),
                        pw.Text(order.shippingAddress.fullName, style: const pw.TextStyle(fontSize: 10)),
                        pw.Text(order.shippingAddress.phone, style: const pw.TextStyle(fontSize: 10)),
                        pw.Text(order.shippingAddress.oneLine, style: const pw.TextStyle(fontSize: 10)),
                      ],
                    ),
                  ),
                  // Order Specs
                  pw.Container(
                    width: 200,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _pdfMetaRow('Order Number:', order.orderNumber),
                        _pdfMetaRow('Order Date:', shortDate(order.createdAt)),
                        _pdfMetaRow('Payment Method:', order.paymentMethod.toUpperCase()),
                        _pdfMetaRow('Order Status:', order.status.toUpperCase()),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 24),

              // Line Items Table
              pw.TableHelper.fromTextArray(
                border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 10),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo900),
                cellHeight: 26,
                cellStyle: const pw.TextStyle(fontSize: 9),
                cellAlignment: pw.Alignment.centerLeft,
                headerAlignment: pw.Alignment.centerLeft,
                headers: ['Item Description', 'Variant', 'Qty', 'Unit Price', 'Total'],
                data: order.items.map((item) {
                  return [
                    item.name,
                    item.variantLabel ?? '-',
                    '${item.quantity}',
                    money(item.price),
                    money(item.price * item.quantity),
                  ];
                }).toList(),
              ),
              pw.SizedBox(height: 16),

              // Summary Box
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Container(
                    width: 220,
                    child: pw.Column(
                      children: [
                        _pdfSummaryRow('Subtotal', money(subtotal)),
                        if (discount > 0) _pdfSummaryRow('Discount', '-${money(discount)}'),
                        _pdfSummaryRow('Shipping Fee', money(shipping)),
                        pw.Divider(color: PdfColors.grey400),
                        _pdfSummaryRow(
                          'Grand Total',
                          money(grandTotal),
                          isTotal: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              pw.Spacer(),

              // Footer Note
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 8),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Thank you for shopping with Store Master!', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900)),
                  pw.Text('Page 1 of 1', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                ],
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _pdfMetaRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
          pw.Text(value, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
        ],
      ),
    );
  }

  static pw.Widget _pdfSummaryRow(String label, String value, {bool isTotal = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: isTotal ? 11 : 9,
              fontWeight: isTotal ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: isTotal ? PdfColors.indigo900 : PdfColors.grey800,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: isTotal ? 12 : 9,
              fontWeight: pw.FontWeight.bold,
              color: isTotal ? PdfColors.indigo900 : PdfColors.black,
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> printInvoice(BuildContext context, Order order) async {
    final pdfBytes = await generatePdf(order);
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: 'Invoice_${order.orderNumber}',
    );
  }

  static Future<void> downloadPdf(BuildContext context, Order order) async {
    final pdfBytes = await generatePdf(order);
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: 'Invoice_${order.orderNumber}.pdf',
    );
  }
}
