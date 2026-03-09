import 'dart:io';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart' as intl;
import 'dart:convert';
import '../database/app_database.dart';
import '../di/injection.dart';

class PdfService {
  static Future<void> generateInvoicePdf({
    required SaleInvoice invoice,
    required List<dynamic> items,
    Customer? customer,
  }) async {
    final pdf = pw.Document();
    final db = sl<AppDatabase>();
    final settings = await db.settingsDao.getSettings();
    final String currency = settings?.currency ?? '﷼';
    final font = await PdfGoogleFonts.cairoRegular();
    final fontBold = await PdfGoogleFonts.cairoBold();

    pw.MemoryImage? riyalIcon;
    if (currency == '﷼') {
      try {
        final ByteData bytes = await rootBundle.load('assets/Saudi_Riyal_Symbol-1.png');
        riyalIcon = pw.MemoryImage(bytes.buffer.asUint8List());
      } catch (e) {}
    }

    pw.MemoryImage? logoImage;
    if (settings?.logoPath != null && File(settings!.logoPath!).existsSync()) {
      logoImage = pw.MemoryImage(File(settings.logoPath!).readAsBytesSync());
    }

    final qrData = _generateZatcaQrCode(
      sellerName: settings?.companyName ?? 'N/A',
      vatNumber: settings?.taxNumber ?? 'N/A',
      timestamp: invoice.date,
      totalAmount: invoice.total,
      vatAmount: invoice.tax,
      invoiceHash: invoice.invoiceHash ?? '',
    );

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        build: (pw.Context context) {
          return pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(settings?.companyName ?? 'نظام المحاسبة', 
                            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
                        if (settings?.address != null) pw.Text(settings!.address!),
                        if (settings?.phone != null) pw.Text('هاتف: ${settings!.phone}'),
                        if (settings?.taxNumber != null) pw.Text('الرقم الضريبي: ${settings!.taxNumber}'),
                      ],
                    ),
                    if (logoImage != null)
                      pw.Container(width: 70, height: 70, child: pw.Image(logoImage)),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Divider(thickness: 1),
                pw.Center(child: pw.Text(customer == null ? 'فاتورة ضريبية مبسطة' : 'فاتورة ضريبية', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold))),
                pw.SizedBox(height: 15),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                      pw.Text('رقم الفاتورة: ${invoice.invoiceNumber}'),
                      pw.Text('تاريخ الإصدار: ${intl.DateFormat('yyyy-MM-dd HH:mm:ss').format(invoice.date)}'),
                    ]),
                    if (customer != null)
                      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                        pw.Text('العميل: ${customer.name}'),
                        if (customer.taxNumber != null) pw.Text('الرقم الضريبي للعميل: ${customer.taxNumber}'),
                      ]),
                  ],
                ),
                pw.SizedBox(height: 20),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(1.2),
                    1: const pw.FlexColumnWidth(1),
                    2: const pw.FlexColumnWidth(1),
                    3: const pw.FlexColumnWidth(1),
                    4: const pw.FlexColumnWidth(3),
                  },
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                      children: [
                        _buildHeaderCell('الإجمالي'),
                        _buildHeaderCell('الضريبة'),
                        _buildHeaderCell('سعر الوحدة'),
                        _buildHeaderCell('الكمية'),
                        _buildHeaderCell('البيان'),
                      ],
                    ),
                    ...items.map((row) {
                      final item = row.readTable(db.saleInvoiceItems);
                      final product = row.readTable(db.products);
                      return pw.TableRow(
                        children: [
                          _buildDataCell(item.total.toStringAsFixed(2)),
                          _buildDataCell('${settings?.vatRate ?? 15}%'),
                          _buildDataCell(item.price.toStringAsFixed(2)),
                          _buildDataCell(item.quantity.toString()),
                          _buildDataCell(product.name),
                        ],
                      );
                    }),
                  ],
                ),
                pw.SizedBox(height: 20),
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Container(width: 120, height: 120, child: pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: qrData)),
                    pw.Container(
                      width: 250,
                      child: pw.Column(
                        children: [
                          _buildTotalRowWithIcon('المجموع (بدون ضريبة):', invoice.subtotal, riyalIcon, currency),
                          _buildTotalRowWithIcon('إجمالي الضريبة:', invoice.tax, riyalIcon, currency),
                          if (invoice.discount > 0) _buildTotalRowWithIcon('إجمالي الخصم:', invoice.discount, riyalIcon, currency),
                          pw.Divider(),
                          _buildTotalRowWithIcon('إجمالي الفاتورة:', invoice.total, riyalIcon, currency, isBold: true),
                          _buildTotalRowWithIcon('المبلغ المدفوع:', invoice.paid, riyalIcon, currency),
                          _buildTotalRowWithIcon('المبلغ المتبقي:', invoice.remaining, riyalIcon, currency),
                        ],
                      ),
                    ),
                  ],
                ),
                pw.Spacer(),
                pw.Divider(),
                pw.Center(child: pw.Text('هذه فاتورة إلكترونية معتمدة من هيئة الزكاة والضريبة والجمارك', style: const pw.TextStyle(fontSize: 8))),
              ],
            ),
          );
        },
      ),
    );
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  static Future<void> generateTrialBalancePdf({
    required List<Account> accounts,
    required double totalDebit,
    required double totalCredit,
  }) async {
    final pdf = pw.Document();
    final db = sl<AppDatabase>();
    final settings = await db.settingsDao.getSettings();
    final font = await PdfGoogleFonts.cairoRegular();
    final fontBold = await PdfGoogleFonts.cairoBold();
    final fmt = intl.NumberFormat('#,##0.00', 'ar');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        build: (pw.Context context) {
          return [
            pw.Directionality(
              textDirection: pw.TextDirection.rtl,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(settings?.companyName ?? 'نظام المحاسبة', 
                              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                          if (settings?.taxNumber != null) pw.Text('الرقم الضريبي: ${settings!.taxNumber}'),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text('ميزان المراجعة بالأرصدة', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                          pw.Text('التاريخ: ${intl.DateFormat('yyyy-MM-dd').format(DateTime.now())}'),
                        ],
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 20),
                  pw.Table(
                    border: pw.TableBorder.all(color: PdfColors.grey300),
                    columnWidths: {
                      0: const pw.FlexColumnWidth(1), // دائن
                      1: const pw.FlexColumnWidth(1), // مدين
                      2: const pw.FlexColumnWidth(3), // اسم الحساب
                      3: const pw.FlexColumnWidth(1.2), // الكود
                    },
                    children: [
                      pw.TableRow(
                        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                        children: [
                          _buildHeaderCell('دائن'),
                          _buildHeaderCell('مدين'),
                          _buildHeaderCell('اسم الحساب'),
                          _buildHeaderCell('الكود'),
                        ],
                      ),
                      ...accounts.map((acc) => pw.TableRow(
                        children: [
                          _buildDataCell(acc.creditBalance > 0 ? fmt.format(acc.creditBalance) : '0.00'),
                          _buildDataCell(acc.debitBalance > 0 ? fmt.format(acc.debitBalance) : '0.00'),
                          _buildDataCell(acc.name),
                          _buildDataCell(acc.code),
                        ],
                      )).toList(),
                      pw.TableRow(
                        decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(5),
                            child: pw.Center(child: pw.Text(fmt.format(totalCredit), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(5),
                            child: pw.Center(child: pw.Text(fmt.format(totalDebit), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(5),
                            child: pw.Center(child: pw.Text('الإجمالي', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
                          ),
                          pw.Text(''),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ];
        },
      ),
    );
    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  static Future<void> generateLedgerPdf({
    required Account account,
    required List<dynamic> items,
    required DateTime from,
    required DateTime to,
  }) async {
    final pdf = pw.Document();
    final db = sl<AppDatabase>();
    final settings = await db.settingsDao.getSettings();
    final font = await PdfGoogleFonts.cairoRegular();
    final fontBold = await PdfGoogleFonts.cairoBold();
    final fmt = intl.NumberFormat('#,##0.00', 'ar');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        build: (pw.Context context) {
          return [
            pw.Directionality(
              textDirection: pw.TextDirection.rtl,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(settings?.companyName ?? 'نظام المحاسبة', 
                              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                          if (settings?.taxNumber != null) pw.Text('الرقم الضريبي: ${settings!.taxNumber}'),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text('كشف حساب تفصيلي', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                          pw.Text('التاريخ: ${intl.DateFormat('yyyy-MM-dd').format(DateTime.now())}'),
                        ],
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 10),
                  pw.Divider(),
                  pw.SizedBox(height: 10),
                  pw.Text('الحساب: ${account.name} (${account.code})', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('الفترة: من ${intl.DateFormat('yyyy-MM-dd').format(from)} إلى ${intl.DateFormat('yyyy-MM-dd').format(to)}'),
                  pw.SizedBox(height: 20),
                  pw.Table(
                    border: pw.TableBorder.all(color: PdfColors.grey300),
                    columnWidths: {
                      0: const pw.FlexColumnWidth(1), // دائن
                      1: const pw.FlexColumnWidth(1), // مدين
                      2: const pw.FlexColumnWidth(3), // البيان
                      3: const pw.FlexColumnWidth(1.5), // التاريخ
                    },
                    children: [
                      pw.TableRow(
                        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                        children: [
                          _buildHeaderCell('دائن'),
                          _buildHeaderCell('مدين'),
                          _buildHeaderCell('البيان'),
                          _buildHeaderCell('التاريخ'),
                        ],
                      ),
                      ...items.map((row) {
                        final item = row.readTable(db.journalEntryItems);
                        final entry = row.readTable(db.journalEntries);
                        return pw.TableRow(
                          children: [
                            _buildDataCell(item.credit > 0 ? fmt.format(item.credit) : '0.00'),
                            _buildDataCell(item.debit > 0 ? fmt.format(item.debit) : '0.00'),
                            _buildDataCell(entry.description ?? ''),
                            _buildDataCell(intl.DateFormat('yyyy-MM-dd').format(entry.date)),
                          ],
                        );
                      }).toList(),
                    ],
                  ),
                ],
              ),
            ),
          ];
        },
      ),
    );
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  static pw.Widget _buildHeaderCell(String label) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Center(child: pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
    );
  }

  static pw.Widget _buildDataCell(String label) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Center(child: pw.Text(label, style: const pw.TextStyle(fontSize: 10))),
    );
  }

  static pw.Widget _buildTotalRowWithIcon(String label, double amount, pw.MemoryImage? icon, String currency, {bool isBold = false}) {
    final fmt = intl.NumberFormat('#,##0.00', 'ar');
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Flexible(child: pw.Text(label, style: pw.TextStyle(fontSize: 9, fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal))),
          pw.Row(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Text(fmt.format(amount), style: pw.TextStyle(fontSize: 10, fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal)),
              pw.SizedBox(width: 4),
              if (icon != null) 
                pw.Image(icon, width: 9, height: 9)
              else 
                pw.Text(' $currency', style: const pw.TextStyle(fontSize: 9)),
            ],
          ),
        ],
      ),
    );
  }

  static Future<void> generateFinancialReportPdf({
    required String title,
    required List<Map<String, dynamic>> data,
    required double total,
  }) async {
    final pdf = pw.Document();
    final db = sl<AppDatabase>();
    final settings = await db.settingsDao.getSettings();
    final font = await PdfGoogleFonts.cairoRegular();
    final fontBold = await PdfGoogleFonts.cairoBold();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        build: (pw.Context context) {
          return pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(child: pw.Text(settings?.companyName ?? 'نظام المحاسبة', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold))),
                pw.Center(child: pw.Text(title, style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold))),
                pw.SizedBox(height: 20),
                pw.Table(
                  border: pw.TableBorder.all(),
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('المبلغ (﷼)', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('البيان', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                      ],
                    ),
                    ...data.map((item) => pw.TableRow(
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(intl.NumberFormat('#,##0.00').format(item['amount']))),
                        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(item['name'])),
                      ],
                    )),
                  ],
                ),
                pw.SizedBox(height: 20),
                pw.Divider(),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('الإجمالي النهائي:', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                    pw.Text('${intl.NumberFormat('#,##0.00').format(total)} ﷼', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  static String _generateZatcaQrCode({
    required String sellerName,
    required String vatNumber,
    required DateTime timestamp,
    required double totalAmount,
    required double vatAmount,
    required String invoiceHash,
  }) {
    final String timeStr = intl.DateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'").format(timestamp.toUtc());
    final BytesBuilder bytesBuilder = BytesBuilder();
    _appendTlv(bytesBuilder, 1, sellerName);
    _appendTlv(bytesBuilder, 2, vatNumber);
    _appendTlv(bytesBuilder, 3, timeStr);
    _appendTlv(bytesBuilder, 4, totalAmount.toStringAsFixed(2));
    _appendTlv(bytesBuilder, 5, vatAmount.toStringAsFixed(2));
    if (invoiceHash.isNotEmpty) {
      _appendTlv(bytesBuilder, 6, invoiceHash);
    }
    return base64Encode(bytesBuilder.toBytes());
  }

  static void _appendTlv(BytesBuilder builder, int tag, String value) {
    final List<int> valueBytes = utf8.encode(value);
    builder.addByte(tag);
    builder.addByte(valueBytes.length);
    builder.add(valueBytes);
  }
}

class BytesBuilder {
  final List<int> _bytes = [];
  void addByte(int byte) => _bytes.add(byte);
  void add(List<int> bytes) => _bytes.addAll(bytes);
  List<int> toBytes() => _bytes;
}
