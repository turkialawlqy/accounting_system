import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/di/injection.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';

class VatReportPage extends StatefulWidget {
  const VatReportPage({super.key});

  @override
  State<VatReportPage> createState() => _VatReportPageState();
}

class _VatReportPageState extends State<VatReportPage> {
  DateTime _from = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _to = DateTime.now();
  Map<String, double>? _summary;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadVatSummary();
  }

  Future<void> _loadVatSummary() async {
    setState(() => _isLoading = true);
    final db = sl<AppDatabase>();
    final summary = await db.reportsDao.getVatSummary(from: _from, to: _to);
    setState(() {
      _summary = summary;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00', 'ar');

    return Scaffold(
      appBar: AppBar(title: const Text('تقرير الإقرار الضريبي')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.date_range, color: AppColors.primary),
                title: const Text('فترة الإقرار'),
                subtitle: Text('${DateFormat('yyyy-MM-dd').format(_from)} - ${DateFormat('yyyy-MM-dd').format(_to)}'),
                onTap: () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                    initialDateRange: DateTimeRange(start: _from, end: _to),
                  );
                  if (picked != null) {
                    setState(() {
                      _from = picked.start;
                      _to = picked.end;
                    });
                    _loadVatSummary();
                  }
                },
              ),
            ),
          ),
          if (_isLoading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (_summary != null)
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildSectionTitle('المبيعات (المخرجات)'),
                  _buildVatRow('إجمالي المبيعات الخاضعة', _summary!['taxableSales']!, false),
                  _buildVatRow('ضريبة المبيعات (15%)', _summary!['outputVat']!, true, color: Colors.blue),
                  const Divider(height: 32),
                  _buildSectionTitle('المشتريات (المدخلات)'),
                  _buildVatRow('إجمالي المشتريات الخاضعة', _summary!['taxablePurchases']!, false),
                  _buildVatRow('ضريبة المشتريات (15%)', _summary!['inputVat']!, true, color: Colors.orange),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      children: [
                        const Text('صافي الضريبة المستحقة للهيئة', 
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
                        const SizedBox(height: 8),
                        Text('${fmt.format(_summary!['netVat']!)} ر.س',
                            style: TextStyle(
                              fontSize: 24, 
                              fontWeight: FontWeight.bold, 
                              color: _summary!['netVat']! >= 0 ? AppColors.danger : Colors.green,
                              fontFamily: 'Cairo'
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
    );
  }

  Widget _buildVatRow(String label, double value, bool isTax, {Color? color}) {
    final fmt = NumberFormat('#,##0.00', 'ar');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: isTax ? Colors.black87 : Colors.grey[600], fontWeight: isTax ? FontWeight.bold : FontWeight.normal)),
          Text('${fmt.format(value)} ر.س', 
              style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}
