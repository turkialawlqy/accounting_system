import 'package:flutter/cupertino.dart' as pw;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/database/app_database.dart';
import '../../core/di/injection.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/pdf_service.dart';

class FinancialStatementsPage extends StatefulWidget {
  const FinancialStatementsPage({super.key});

  @override
  State<FinancialStatementsPage> createState() => _FinancialStatementsPageState();
}

class _FinancialStatementsPageState extends State<FinancialStatementsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Account> _allAccounts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    final db = sl<AppDatabase>();
    final accounts = await db.accountsDao.getAllAccounts();
    setState(() {
      _allAccounts = accounts;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('القوائم المالية'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'قائمة الدخل (P&L)'),
            Tab(text: 'الميزانية العمومية'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () => _exportPdf(),
          ),
        ],
      ),
      body: _loading 
        ? const Center(child: CircularProgressIndicator())
        : TabBarView(
            controller: _tabController,
            children: [
              _buildIncomeStatement(),
              _buildBalanceSheet(),
            ],
          ),
    );
  }

  Widget _buildIncomeStatement() {
    final revenueAccounts = _allAccounts.where((a) => a.type == 'Revenue' && !a.isGroup).toList();
    final expenseAccounts = _allAccounts.where((a) => a.type == 'Expenses' && !a.isGroup).toList();

    double totalRevenue = revenueAccounts.fold(0.0, (sum, a) => sum + (a.creditBalance - a.debitBalance));
    double totalExpenses = expenseAccounts.fold(0.0, (sum, a) => sum + (a.debitBalance - a.creditBalance));
    double netProfit = totalRevenue - totalExpenses;

    final fmt = NumberFormat('#,##0.00', 'ar');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSectionHeader('الإيرادات'),
        ...revenueAccounts.map((a) => _buildAccountRow(a.name, a.creditBalance - a.debitBalance)),
        const Divider(),
        _buildTotalRow('إجمالي الإيرادات', totalRevenue),
        const SizedBox(height: 24),
        _buildSectionHeader('المصروفات'),
        ...expenseAccounts.map((a) => _buildAccountRow(a.name, a.debitBalance - a.creditBalance)),
        const Divider(),
        _buildTotalRow('إجمالي المصروفات', totalExpenses),
        const SizedBox(height: 32),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: netProfit >= 0 ? Colors.green[50] : Colors.red[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: netProfit >= 0 ? Colors.green : Colors.red),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(netProfit >= 0 ? 'صافي الربح' : 'صافي الخسارة', 
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text('${fmt.format(netProfit)} ﷼', 
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: netProfit >= 0 ? Colors.green : Colors.red)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceSheet() {
    final assetAccounts = _allAccounts.where((a) => a.type == 'Assets' && !a.isGroup).toList();
    final liabilityAccounts = _allAccounts.where((a) => a.type == 'Liabilities' && !a.isGroup).toList();
    final equityAccounts = _allAccounts.where((a) => a.type == 'Equity' && !a.isGroup).toList();

    // حساب صافي الربح لإضافته لحقوق الملكية
    double totalRevenue = _allAccounts.where((a) => a.type == 'Revenue' && !a.isGroup)
        .fold(0.0, (sum, a) => sum + (a.creditBalance - a.debitBalance));
    double totalExpenses = _allAccounts.where((a) => a.type == 'Expenses' && !a.isGroup)
        .fold(0.0, (sum, a) => sum + (a.debitBalance - a.creditBalance));
    double netProfit = totalRevenue - totalExpenses;

    double totalAssets = assetAccounts.fold(0.0, (sum, a) => sum + (a.debitBalance - a.creditBalance));
    double totalLiabilities = liabilityAccounts.fold(0.0, (sum, a) => sum + (a.creditBalance - a.debitBalance));
    double totalEquity = equityAccounts.fold(0.0, (sum, a) => sum + (a.creditBalance - a.debitBalance)) + netProfit;

    final fmt = NumberFormat('#,##0.00', 'ar');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSectionHeader('الأصول'),
        ...assetAccounts.map((a) => _buildAccountRow(a.name, a.debitBalance - a.creditBalance)),
        const Divider(),
        _buildTotalRow('إجمالي الأصول', totalAssets, color: Colors.blue),
        const SizedBox(height: 24),
        _buildSectionHeader('الخصوم وحقوق الملكية'),
        _buildSubSection('الخصوم'),
        ...liabilityAccounts.map((a) => _buildAccountRow(a.name, a.creditBalance - a.debitBalance)),
        _buildTotalRow('إجمالي الخصوم', totalLiabilities),
        const SizedBox(height: 16),
        _buildSubSection('حقوق الملكية'),
        ...equityAccounts.map((a) => _buildAccountRow(a.name, a.creditBalance - a.debitBalance)),
        _buildAccountRow('أرباح / خسائر العام', netProfit),
        _buildTotalRow('إجمالي حقوق الملكية', totalEquity),
        const Divider(thickness: 2),
        _buildTotalRow('إجمالي الخصوم وحقوق الملكية', totalLiabilities + totalEquity, color: Colors.blue),
        const SizedBox(height: 20),
        if ((totalAssets - (totalLiabilities + totalEquity)).abs() > 0.01)
          const Text('⚠️ تحذير: الميزانية غير متزنة', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.center),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
    );
  }

  Widget _buildSubSection(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
      child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
    );
  }

  Widget _buildAccountRow(String name, double amount) {
    final fmt = NumberFormat('#,##0.00', 'ar');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(name, style: const TextStyle(fontSize: 14)),
          Text('${fmt.format(amount)} ﷼', style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildTotalRow(String title, double amount, {Color? color}) {
    final fmt = NumberFormat('#,##0.00', 'ar');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
          Text('${fmt.format(amount)} ﷼', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  void _exportPdf() async {
    // سيتم استدعاء خدمة الـ PDF هنا
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('جاري تجهيز التقرير...')));
    // سيتم تنفيذ دالة PDF في الخطوة التالية
  }
}
