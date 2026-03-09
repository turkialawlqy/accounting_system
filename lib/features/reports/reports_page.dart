import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../core/theme/app_theme.dart';
import 'bloc/reports_bloc.dart';
import 'trial_balance_page.dart';
import 'ledger_page.dart';
import 'vat_report_page.dart';
import 'profit_loss_page.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'القوائم المالية والتقارير',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Cairo'),
          ),
          const SizedBox(height: 20),
          _buildReportCategory('التقارير المحاسبية الأساسية', [
            _ReportMenuItem(
              title: 'ميزان المراجعة',
              subtitle: 'أرصدة الحسابات المدينة والدائنة',
              icon: Icons.account_balance,
              color: Colors.blue,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TrialBalancePage())),
            ),
            _ReportMenuItem(
              title: 'كشف حساب تفصيلي',
              subtitle: 'حركة الحساب خلال فترة معينة',
              icon: Icons.list_alt,
              color: Colors.purple,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LedgerPage())),
            ),
          ]),
          const SizedBox(height: 20),
          _buildReportCategory('تقارير الضرائب والمبيعات', [
            _ReportMenuItem(
              title: 'الإقرار الضريبي (VAT)',
              subtitle: 'ملخص ضريبة القيمة المضافة',
              icon: Icons.calculate,
              color: Colors.orange,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VatReportPage())),
            ),
            _ReportMenuItem(
              title: 'ملخص الأرباح والخسائر',
              subtitle: 'المبيعات مقابل المشتريات (تقديري)',
              icon: Icons.pie_chart,
              color: Colors.green,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfitLossPage())),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildReportCategory(String title, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 8, bottom: 8),
          child: Text(title, style: const TextStyle(fontSize: 14, color: Colors.grey, fontWeight: FontWeight.bold)),
        ),
        ...items,
      ],
    );
  }
}

class _ReportMenuItem extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ReportMenuItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
      ),
    );
  }
}
