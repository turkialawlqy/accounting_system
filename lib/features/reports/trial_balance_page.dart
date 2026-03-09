import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/database/app_database.dart';
import '../../core/di/injection.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/pdf_service.dart';

class TrialBalancePage extends StatefulWidget {
  const TrialBalancePage({super.key});

  @override
  State<TrialBalancePage> createState() => _TrialBalancePageState();
}

class _TrialBalancePageState extends State<TrialBalancePage> {
  List<Account> _accounts = [];
  bool _loading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final db = sl<AppDatabase>();
    final accounts = await db.accountsDao.getAllAccounts();
    setState(() {
      _accounts = accounts.where((a) => !a.isGroup).toList();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00', 'ar');
    
    final filteredAccounts = _accounts.where((a) => 
      a.name.contains(_searchQuery) || a.code.contains(_searchQuery)
    ).toList();

    double totalDebit = filteredAccounts.fold(0, (sum, a) => sum + a.debitBalance);
    double totalCredit = filteredAccounts.fold(0, (sum, a) => sum + a.creditBalance);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('ميزان المراجعة بالأرصدة', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'تحديث البيانات',
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () {
              PdfService.generateTrialBalancePdf(
                accounts: filteredAccounts,
                totalDebit: totalDebit,
                totalCredit: totalCredit,
              );
            },
            tooltip: 'تصدير PDF',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading 
        ? const Center(child: CircularProgressIndicator())
        : Column(
            children: [
              _buildSummaryHeader(totalDebit, totalCredit, fmt),
              _buildSearchBar(),
              Expanded(
                child: _buildBalanceTable(filteredAccounts, fmt),
              ),
            ],
          ),
    );
  }

  Widget _buildSummaryHeader(double totalDebit, double totalCredit, NumberFormat fmt) {
    final isBalanced = (totalDebit - totalCredit).abs() < 0.01;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(child: _buildSummaryItem('إجمالي المدين', totalDebit, Colors.blue, Icons.arrow_downward)),
            const VerticalDivider(width: 40),
            Expanded(child: _buildSummaryItem('إجمالي الدائن', totalCredit, Colors.red, Icons.arrow_upward)),
            const VerticalDivider(width: 40),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isBalanced ? Icons.check_circle : Icons.warning,
                    color: isBalanced ? Colors.green : Colors.orange,
                    size: 30,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isBalanced ? 'الميزان متزن' : 'الميزان غير متزن',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isBalanced ? Colors.green : Colors.orange,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String title, double amount, Color color, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(title, style: TextStyle(fontSize: 13, color: Colors.grey[600], fontWeight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 8),
        FittedBox(
          child: Text(
            NumberFormat('#,##0.00').format(amount), 
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color, letterSpacing: 0.5),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        onChanged: (val) => setState(() => _searchQuery = val),
        decoration: InputDecoration(
          hintText: 'بحث باسم الحساب أو الكود...',
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
        ),
      ),
    );
  }

  Widget _buildBalanceTable(List<Account> accounts, NumberFormat fmt) {
    if (accounts.isEmpty) {
      return const Center(child: Text('لا توجد بيانات للعرض'));
    }

    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: SingleChildScrollView(
          child: Table(
            columnWidths: const {
              0: FlexColumnWidth(1.5),
              1: FlexColumnWidth(3),
              2: FlexColumnWidth(2),
              3: FlexColumnWidth(2),
            },
            children: [
              TableRow(
                decoration: BoxDecoration(color: AppColors.primary),
                children: const [
                  _HeaderCell('الكود'),
                  _HeaderCell('اسم الحساب'),
                  _HeaderCell('مدين'),
                  _HeaderCell('دائن'),
                ],
              ),
              ...accounts.asMap().entries.map((entry) {
                final idx = entry.key;
                final acc = entry.value;
                final isEven = idx % 2 == 0;
                return TableRow(
                  decoration: BoxDecoration(
                    color: isEven ? Colors.white : Colors.grey[50],
                    border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
                  ),
                  children: [
                    _DataCell(acc.code),
                    _DataCell(acc.name, isBold: true, align: TextAlign.right),
                    _DataCell(
                      acc.debitBalance > 0 ? fmt.format(acc.debitBalance) : '0.00',
                      color: Colors.blue[700],
                    ),
                    _DataCell(
                      acc.creditBalance > 0 ? fmt.format(acc.creditBalance) : '0.00',
                      color: Colors.red[700],
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String text;
  const _HeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14.0),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
      ),
    );
  }
}

class _DataCell extends StatelessWidget {
  final String text;
  final Color? color;
  final bool isBold;
  final TextAlign align;

  const _DataCell(this.text, {this.color, this.isBold = false, this.align = TextAlign.center});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14.0),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          color: color ?? Colors.black87,
          fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          fontSize: 13,
        ),
      ),
    );
  }
}
