import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/theme/app_theme.dart';
import 'bloc/reports_bloc.dart';

class ProfitLossPage extends StatefulWidget {
  const ProfitLossPage({super.key});

  @override
  State<ProfitLossPage> createState() => _ProfitLossPageState();
}

class _ProfitLossPageState extends State<ProfitLossPage> {
  DateTime _from = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _to = DateTime.now();

  @override
  void initState() {
    super.initState();
    context.read<ReportsBloc>().add(LoadReportByDateRange(_from, _to));
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (picked != null) {
      setState(() {
        _from = picked.start;
        _to = picked.end;
      });
      context.read<ReportsBloc>().add(LoadReportByDateRange(_from, _to));
    }
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00', 'ar');
    final dateFmt = DateFormat('yyyy-MM-dd');

    return Scaffold(
      appBar: AppBar(
        title: const Text('ملخص الأرباح والخسائر'),
        actions: [
          IconButton(icon: const Icon(Icons.calendar_today), onPressed: _pickDateRange),
        ],
      ),
      body: BlocBuilder<ReportsBloc, ReportsState>(
        builder: (context, state) {
          if (state is ReportsLoading) return const Center(child: CircularProgressIndicator());
          
          double sales = 0;
          double purchases = 0;
          double profit = 0;

          if (state is ReportLoaded) {
            sales = state.totalSales;
            purchases = state.totalPurchases;
            profit = state.profit;
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text('الفترة: ${dateFmt.format(_from)} إلى ${dateFmt.format(_to)}', 
                        style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 20),
                      _buildSummaryRow('إجمالي المبيعات', sales, Colors.green),
                      const Divider(),
                      _buildSummaryRow('إجمالي المشتريات', purchases, Colors.red),
                      const Divider(),
                      _buildSummaryRow('صافي الربح التقديري', profit, profit >= 0 ? Colors.blue : Colors.deepOrange, isBold: true),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text('تحليل بياني', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 16),
              SizedBox(
                height: 250,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 0,
                    centerSpaceRadius: 40,
                    sections: [
                      PieChartSectionData(
                        color: Colors.green,
                        value: sales > 0 ? sales : 1,
                        title: 'مبيعات',
                        radius: 50,
                        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      PieChartSectionData(
                        color: Colors.red,
                        value: purchases > 0 ? purchases : 1,
                        title: 'مشتريات',
                        radius: 50,
                        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),
              _InfoBox(
                title: 'ملاحظة محاسبية',
                message: 'هذا الربح تقديري بناءً على الفرق بين قيمة المبيعات وتكلفة المشتريات خلال الفترة المحددة.',
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryRow(String title, double value, Color color, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, fontSize: 15)),
          Text('${NumberFormat('#,##0.00').format(value)} ﷼', 
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String title;
  final String message;
  const _InfoBox({required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.blue.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blue.withOpacity(0.2))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
          const SizedBox(height: 4),
          Text(message, style: const TextStyle(fontSize: 13, color: Colors.black87)),
        ],
      ),
    );
  }
}
