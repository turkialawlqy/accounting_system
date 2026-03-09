import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:drift/drift.dart' as drift;
import '../../core/di/injection.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';
import 'bloc/journal_bloc.dart';
import '../accounts/bloc/accounts_bloc.dart';

class JournalEntriesPage extends StatelessWidget {
  const JournalEntriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<JournalBloc>()..add(LoadJournalEntries())),
        BlocProvider(create: (_) => sl<AccountsBloc>()..add(LoadAccounts())),
      ],
      child: const _JournalEntriesView(),
    );
  }
}

class _JournalEntriesView extends StatelessWidget {
  const _JournalEntriesView();

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('القيود اليومية'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<JournalBloc>().add(LoadJournalEntries()),
          ),
        ],
      ),
      body: BlocBuilder<JournalBloc, JournalState>(
        builder: (context, state) {
          if (state is JournalLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is JournalLoaded) {
            if (state.entries.isEmpty) {
              return const Center(child: Text('لا توجد قيود مسجلة بعد'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: state.entries.length,
              itemBuilder: (context, index) {
                final entry = state.entries[index];
                return Card(
                  child: ListTile(
                    title: Text(entry.description ?? 'بدون وصف'),
                    subtitle: Text(dateFmt.format(entry.date)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showEntryDetails(context, entry),
                  ),
                );
              },
            );
          }
          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddManualEntryDialog(context),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _showEntryDetails(BuildContext context, JournalEntry entry) async {
    final db = sl<AppDatabase>();
    final items = await db.journalEntriesDao.getEntryItems(entry.id);
    final fmt = NumberFormat('#,##0.00', 'ar');

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تفاصيل القيد - ${entry.id}'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('البيان: ${entry.description ?? "-"}'),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('الحساب')),
                      DataColumn(label: Text('مدين'), numeric: true),
                      DataColumn(label: Text('دائن'), numeric: true),
                    ],
                    rows: items.map((row) {
                      final item = row.readTable(db.journalEntryItems);
                      final account = row.readTable(db.accounts);
                      return DataRow(cells: [
                        DataCell(Text(account.name)),
                        DataCell(Text(item.debit > 0 ? fmt.format(item.debit) : '')),
                        DataCell(Text(item.credit > 0 ? fmt.format(item.credit) : '')),
                      ]);
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
        ],
      ),
    );
  }

  void _showAddManualEntryDialog(BuildContext parentContext) {
    final descCtrl = TextEditingController();
    final List<Map<String, dynamic>> rowItems = [
      {'accountId': null, 'debit': 0.0, 'credit': 0.0},
      {'accountId': null, 'debit': 0.0, 'credit': 0.0},
    ];

    showDialog(
      context: parentContext,
      builder: (ctx) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: parentContext.read<AccountsBloc>()),
          BlocProvider.value(value: parentContext.read<JournalBloc>()),
        ],
        child: StatefulBuilder(
          builder: (context, setState) {
            double totalDebit = rowItems.fold(0, (sum, item) => sum + (item['debit'] as double));
            double totalCredit = rowItems.fold(0, (sum, item) => sum + (item['credit'] as double));
            bool isBalanced = totalDebit == totalCredit && totalDebit > 0;

            return AlertDialog(
              title: const Text('قيد يومية يدوي'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: descCtrl,
                        decoration: const InputDecoration(labelText: 'بيان القيد العام'),
                      ),
                      const Divider(height: 32),
                      ...rowItems.asMap().entries.map((entry) {
                        int idx = entry.key;
                        var item = entry.value;
                        return Column(
                          children: [
                            BlocBuilder<AccountsBloc, AccountsState>(
                              builder: (context, state) {
                                if (state is AccountsLoaded) {
                                  return DropdownButtonFormField<int>(
                                    value: item['accountId'],
                                    decoration: InputDecoration(labelText: 'الحساب #${idx + 1}'),
                                    items: state.accounts.where((a) => !a.isGroup).map((a) =>
                                        DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
                                    onChanged: (v) => setState(() => item['accountId'] = v),
                                  );
                                }
                                return const CircularProgressIndicator();
                              },
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    decoration: const InputDecoration(labelText: 'مدين'),
                                    keyboardType: TextInputType.number,
                                    onChanged: (v) => setState(() {
                                      item['debit'] = double.tryParse(v) ?? 0.0;
                                      if (item['debit'] > 0) item['credit'] = 0.0;
                                    }),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextFormField(
                                    decoration: const InputDecoration(labelText: 'دائن'),
                                    keyboardType: TextInputType.number,
                                    onChanged: (v) => setState(() {
                                      item['credit'] = double.tryParse(v) ?? 0.0;
                                      if (item['credit'] > 0) item['debit'] = 0.0;
                                    }),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                          ],
                        );
                      }),
                      TextButton.icon(
                        onPressed: () => setState(() => rowItems.add({'accountId': null, 'debit': 0.0, 'credit': 0.0})),
                        icon: const Icon(Icons.add_circle_outline),
                        label: const Text('إضافة سطر'),
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('إجمالي المدين: $totalDebit', style: TextStyle(color: isBalanced ? Colors.green : Colors.red)),
                          Text('إجمالي الدائن: $totalCredit', style: TextStyle(color: isBalanced ? Colors.green : Colors.red)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
                ElevatedButton(
                  onPressed: isBalanced ? () async {
                    final db = sl<AppDatabase>();
                    final fiscalYear = await db.fiscalYearsDao.getActiveYear();
                    if (fiscalYear == null) return;

                    final List<JournalEntryItemsCompanion> companions = rowItems.map((item) => JournalEntryItemsCompanion(
                      accountId: drift.Value(item['accountId'] as int),
                      debit: drift.Value(item['debit'] as double),
                      credit: drift.Value(item['credit'] as double),
                    )).toList();

                    await db.journalEntriesDao.createEntry(
                      fiscalYearId: fiscalYear.id,
                      description: descCtrl.text,
                      referenceType: 'manual',
                      items: companions,
                    );
                    
                    if (context.mounted) {
                      context.read<JournalBloc>().add(LoadJournalEntries());
                      Navigator.pop(ctx);
                    }
                  } : null,
                  child: const Text('حفظ القيد'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
