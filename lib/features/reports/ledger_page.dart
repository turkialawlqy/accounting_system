import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/di/injection.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/pdf_service.dart';

class LedgerPage extends StatefulWidget {
  final int? initialAccountId;
  const LedgerPage({super.key, this.initialAccountId});

  @override
  State<LedgerPage> createState() => _LedgerPageState();
}

class _LedgerPageState extends State<LedgerPage> {
  int? _selectedAccountId;
  List<Account> _accounts = [];
  List<dynamic> _ledgerItems = [];
  bool _isLoading = false;
  DateTime _from = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _to = DateTime.now();

  @override
  void initState() {
    super.initState();
    _selectedAccountId = widget.initialAccountId;
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    final db = sl<AppDatabase>();
    final accs = await db.accountsDao.getAllAccounts();
    setState(() {
      // جلب كافة الحسابات الفرعية (التي تقبل الحركة)
      _accounts = accs.where((a) => !a.isGroup).toList();
      
      // ترتيب القائمة: خزينة أولاً، ثم عملاء، ثم موردين، ثم البقية
      _accounts.sort((a, b) => a.code.compareTo(b.code));
    });
    if (_selectedAccountId != null) {
      _loadLedger();
    }
  }

  Future<void> _loadLedger() async {
    if (_selectedAccountId == null) return;
    setState(() => _isLoading = true);
    final db = sl<AppDatabase>();
    final items = await db.reportsDao.getAccountLedger(
      _selectedAccountId!,
      from: _from,
      to: _to,
    );
    setState(() {
      _ledgerItems = items;
      _isLoading = false;
    });
  }

  String _getAccountCategory(String code) {
    if (code.startsWith('1101')) return 'خزينة/بنك';
    if (code.startsWith('1103')) return 'عميل';
    if (code.startsWith('2101')) return 'مورد';
    if (code.startsWith('5')) return 'مصروف';
    if (code.startsWith('4')) return 'إيراد';
    return 'آخر';
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00', 'ar');

    return Scaffold(
      appBar: AppBar(
        title: const Text('كشف حساب تفصيلي'),
        actions: [
          if (_selectedAccountId != null && _ledgerItems.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              onPressed: () {
                final account = _accounts.firstWhere((a) => a.id == _selectedAccountId);
                PdfService.generateLedgerPdf(
                  account: account,
                  items: _ledgerItems,
                  from: _from,
                  to: _to,
                );
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    DropdownButtonFormField<int>(
                      value: _selectedAccountId,
                      decoration: const InputDecoration(
                        labelText: 'اختر الحساب (عميل، مورد، صندوق...)',
                        prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                      ),
                      items: _accounts.map((a) => DropdownMenuItem(
                        value: a.id,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(a.name),
                            Text(
                              ' [${_getAccountCategory(a.code)}]',
                              style: const TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                          ],
                        ),
                      )).toList(),
                      onChanged: (v) {
                        setState(() => _selectedAccountId = v);
                        _loadLedger();
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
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
                                _loadLedger();
                              }
                            },
                            icon: const Icon(Icons.date_range),
                            label: Text('الفترة: ${DateFormat('yyyy/MM/dd').format(_from)} - ${DateFormat('yyyy/MM/dd').format(_to)}'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _ledgerItems.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.info_outline, size: 48, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            const Text('لا توجد حركات مالية مسجلة لهذا الحساب'),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _ledgerItems.length,
                        separatorBuilder: (_, __) => const Divider(),
                        itemBuilder: (context, index) {
                          final row = _ledgerItems[index];
                          final item = row.readTable(sl<AppDatabase>().journalEntryItems);
                          final entry = row.readTable(sl<AppDatabase>().journalEntries);
                          
                          return ListTile(
                            title: Text(entry.description ?? 'بدون وصف'),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(DateFormat('yyyy-MM-dd HH:mm').format(entry.date)),
                                if (entry.referenceType != null)
                                  Text('مرجع: ${entry.referenceType}', style: const TextStyle(fontSize: 10, color: Colors.blue)),
                              ],
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (item.debit > 0)
                                  Text('${fmt.format(item.debit)} مدين',
                                      style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                                if (item.credit > 0)
                                  Text('${fmt.format(item.credit)} دائن',
                                      style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
