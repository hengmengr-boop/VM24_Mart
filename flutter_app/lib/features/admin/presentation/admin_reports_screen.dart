import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/core.dart';
import '../data/admin_cubits.dart';
import '../data/admin_service.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();

  Future<void> _pickDateRange(BuildContext context) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      if (context.mounted) {
        context.read<ReportsCubit>().fetch(
              startDate: _startDate.toIso8601String(),
              endDate: _endDate.toIso8601String(),
            );
      }
    }
  }

  Future<void> _exportPdf(ReportData report) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('STORE MASTER - SALES REPORT', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900)),
            pw.SizedBox(height: 4),
            pw.Text('Period: ${shortDate(_startDate)} to ${shortDate(_endDate)}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
            pw.SizedBox(height: 16),
            pw.Divider(color: PdfColors.grey400),
            pw.SizedBox(height: 12),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _pdfStatBox('Total Revenue', money(report.summary.totalRevenue)),
                _pdfStatBox('Total Orders', '${report.summary.totalOrders}'),
                _pdfStatBox('Avg Order Value', money(report.summary.avgOrderValue)),
              ],
            ),
            pw.SizedBox(height: 24),
            pw.Text('Best-Selling Products', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo900),
              cellHeight: 22,
              cellStyle: const pw.TextStyle(fontSize: 8),
              headers: ['Product Name', 'Quantity Sold', 'Total Revenue'],
              data: report.bestSellers.map((b) => [b.name, '${b.totalQuantity}', money(b.totalRevenue)]).toList(),
            ),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => pdf.save(), name: 'Sales_Report');
  }

  pw.Widget _pdfStatBox(String label, String value) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      width: 160,
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.indigo200),
        borderRadius: pw.BorderRadius.circular(6),
        color: PdfColors.indigo50,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
          pw.SizedBox(height: 4),
          pw.Text(value, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900)),
        ],
      ),
    );
  }

  void _exportCsv(ReportData report) {
    final buffer = StringBuffer();
    buffer.writeln('Product ID,Product Name,Quantity Sold,Revenue');
    for (final b in report.bestSellers) {
      buffer.writeln('"${b.id}","${b.name}",${b.totalQuantity},${b.totalRevenue}');
    }
    Clipboard.setData(ClipboardData(text: buffer.toString()));
    showSnack(context, 'CSV report copied to clipboard successfully!');
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (c) => ReportsCubit(c.read<AdminService>())
        ..fetch(
          startDate: _startDate.toIso8601String(),
          endDate: _endDate.toIso8601String(),
        ),
      child: Builder(
        builder: (context) {
          final cubit = context.read<ReportsCubit>();
          return Scaffold(
            body: Column(
              children: [
                // Filter bar
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.4),
                  child: Row(
                    children: [
                      const Icon(Icons.date_range),
                      const SizedBox(width: 8),
                      Text('Range: ${shortDate(_startDate)} - ${shortDate(_endDate)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 16),
                      OutlinedButton.icon(
                        onPressed: () => _pickDateRange(context),
                        icon: const Icon(Icons.edit_calendar_outlined, size: 16),
                        label: const Text('Change Date Range'),
                      ),
                      const Spacer(),
                      BlocBuilder<ReportsCubit, AsyncState<ReportData>>(
                        builder: (context, state) {
                          final data = state.data;
                          if (data == null) return const SizedBox.shrink();
                          return Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _exportCsv(data),
                                icon: const Icon(Icons.copy_outlined, size: 16),
                                label: const Text('Copy CSV'),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.icon(
                                onPressed: () => _exportPdf(data),
                                icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                                label: const Text('Export PDF'),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: BlocBuilder<ReportsCubit, AsyncState<ReportData>>(
                    builder: (context, state) => AsyncView<ReportData>(
                      state: state,
                      onRetry: () => cubit.fetch(
                        startDate: _startDate.toIso8601String(),
                        endDate: _endDate.toIso8601String(),
                      ),
                      builder: (report) => ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          // Summary metrics
                          LayoutBuilder(builder: (context, box) {
                            final w = (box.maxWidth - 32) / 3;
                            return Wrap(
                              spacing: 16,
                              runSpacing: 16,
                              children: [
                                _ReportStatCard(title: 'Total Revenue', value: money(report.summary.totalRevenue), icon: Icons.attach_money, color: Colors.green, width: w < 240 ? box.maxWidth : w),
                                _ReportStatCard(title: 'Total Orders', value: '${report.summary.totalOrders}', icon: Icons.receipt_long, color: Colors.blue, width: w < 240 ? box.maxWidth : w),
                                _ReportStatCard(title: 'Avg Order Value', value: money(report.summary.avgOrderValue), icon: Icons.trending_up, color: Colors.purple, width: w < 240 ? box.maxWidth : w),
                              ],
                            );
                          }),
                          const SizedBox(height: 24),
                          // Best-Selling Products Table
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Best-Selling Products', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 12),
                                  if (report.bestSellers.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 24),
                                      child: Center(child: Text('No product sales recorded in this period')),
                                    )
                                  else
                                    Table(
                                      columnWidths: const {
                                        0: FlexColumnWidth(3),
                                        1: FlexColumnWidth(1),
                                        2: FlexColumnWidth(1),
                                      },
                                      children: [
                                        TableRow(
                                          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor))),
                                          children: const [
                                            Padding(padding: EdgeInsets.all(8), child: Text('Product', style: TextStyle(fontWeight: FontWeight.bold))),
                                            Padding(padding: EdgeInsets.all(8), child: Text('Sold', style: TextStyle(fontWeight: FontWeight.bold))),
                                            Padding(padding: EdgeInsets.all(8), child: Text('Revenue', style: TextStyle(fontWeight: FontWeight.bold))),
                                          ],
                                        ),
                                        ...report.bestSellers.map((b) => TableRow(
                                              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor.withOpacity(0.5)))),
                                              children: [
                                                Padding(padding: const EdgeInsets.all(10), child: Text(b.name)),
                                                Padding(padding: const EdgeInsets.all(10), child: Text('${b.totalQuantity}')),
                                                Padding(padding: const EdgeInsets.all(10), child: Text(money(b.totalRevenue), style: const TextStyle(fontWeight: FontWeight.bold))),
                                              ],
                                            )),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ReportStatCard extends StatelessWidget {
  const _ReportStatCard({required this.title, required this.value, required this.icon, required this.color, required this.width});
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: color.withOpacity(0.12),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 2),
                    Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
