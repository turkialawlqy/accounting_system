import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/injection.dart';
import '../../core/database/app_database.dart';
import 'bloc/accounts_bloc.dart';

class AccountsPage extends StatelessWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<AccountsBloc>()..add(LoadAccounts()),
      child: const _AccountsView(),
    );
  }
}

class _AccountsView extends StatelessWidget {
  const _AccountsView();

  void _showAddAccountDialog(BuildContext context, {Account? parent, Account? toEdit}) async {
    final nameCtrl = TextEditingController(text: toEdit?.name);
    final codeCtrl = TextEditingController(text: toEdit?.code);
    String selectedType = toEdit?.type ?? parent?.type ?? 'Assets';
    bool isGroup = toEdit?.isGroup ?? false;
    final formKey = GlobalKey<FormState>();

    final db = sl<AppDatabase>();
    if (toEdit == null) {
      final suggestedCode = await db.accountsDao.generateNextCode(parent?.id, selectedType);
      codeCtrl.text = suggestedCode;
    }

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => BlocProvider.value(
        value: context.read<AccountsBloc>(),
        child: StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: Text(toEdit != null ? 'تعديل حساب' : (parent == null ? 'إضافة حساب رئيسي' : 'إضافة حساب تابع لـ ${parent.name}')),
            content: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (parent == null && toEdit == null)
                      DropdownButtonFormField<String>(
                        value: selectedType,
                        decoration: const InputDecoration(labelText: 'تصنيف الحساب'),
                        items: const [
                          DropdownMenuItem(value: 'Assets', child: Text('أصول')),
                          DropdownMenuItem(value: 'Liabilities', child: Text('خصوم')),
                          DropdownMenuItem(value: 'Equity', child: Text('حقوق ملكية')),
                          DropdownMenuItem(value: 'Revenue', child: Text('إيرادات')),
                          DropdownMenuItem(value: 'Expenses', child: Text('مصروفات')),
                        ],
                        onChanged: (v) async {
                          selectedType = v!;
                          final newCode = await db.accountsDao.generateNextCode(null, selectedType);
                          setState(() => codeCtrl.text = newCode);
                        },
                      ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: codeCtrl,
                      decoration: const InputDecoration(labelText: 'رقم الحساب (الكود)', enabled: false),
                      style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'اسم الحساب'),
                      validator: (v) => v!.isEmpty ? 'الاسم مطلوب' : null,
                    ),
                    const SizedBox(height: 8),
                    if (toEdit == null)
                      SwitchListTile(
                        title: const Text('حساب رئيسي (مجموعة)'),
                        subtitle: const Text('فعل هذا الخيار إذا كان الحساب سيحتوي على حسابات فرعية'),
                        value: isGroup,
                        onChanged: (v) => setState(() => isGroup = v),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
              ElevatedButton(
                onPressed: () {
                  if (formKey.currentState!.validate()) {
                    if (toEdit != null) {
                      context.read<AccountsBloc>().add(UpdateAccount(
                        toEdit.copyWith(name: nameCtrl.text),
                      ));
                    } else {
                      context.read<AccountsBloc>().add(AddAccount(
                        name: nameCtrl.text,
                        code: codeCtrl.text,
                        parentId: parent?.id,
                        type: selectedType,
                        isGroup: isGroup,
                      ));
                    }
                    Navigator.pop(ctx);
                  }
                },
                child: const Text('حفظ'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOptions(BuildContext context, Account account, List<Account> allAccounts) {
    final hasChildren = allAccounts.any((a) => a.parentId == account.id);
    final isSystemAccount = int.tryParse(account.code) != null && int.parse(account.code) <= 5102 && account.code.length <= 4;

    showModalBottomSheet(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.edit, color: Colors.blue),
            title: const Text('تعديل الحساب'),
            onTap: () {
              Navigator.pop(ctx);
              _showAddAccountDialog(context, toEdit: account);
            },
          ),
          if (!hasChildren && !isSystemAccount)
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('حذف الحساب'),
              onTap: () {
                Navigator.pop(ctx);
                _confirmDelete(context, account);
              },
            ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, Account account) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف الحساب ${account.name}؟'),
        content: const Text('هل أنت متأكد من حذف هذا الحساب؟ لا يمكن التراجع عن هذه العملية إذا كانت هناك قيود مرتبطة به.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              context.read<AccountsBloc>().add(DeleteAccount(account.id));
              Navigator.pop(ctx);
            },
            child: const Text('حذف نهائي', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00', 'ar');

    return Scaffold(
      appBar: AppBar(
        title: const Text('دليل الحسابات'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<AccountsBloc>().add(LoadAccounts()),
          ),
        ],
      ),
      body: BlocBuilder<AccountsBloc, AccountsState>(
        builder: (context, state) {
          if (state is AccountsLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is AccountsLoaded) {
            final rootAccounts = state.accounts.where((a) => a.parentId == null).toList();
            return ListView.builder(
              itemCount: rootAccounts.length,
              itemBuilder: (context, index) {
                return _AccountTile(
                  account: rootAccounts[index],
                  allAccounts: state.accounts,
                  fmt: fmt,
                  onAddChild: (parent) => _showAddAccountDialog(context, parent: parent),
                  onLongPress: (acc) => _showOptions(context, acc, state.accounts),
                );
              },
            );
          }
          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddAccountDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  final Account account;
  final List<Account> allAccounts;
  final NumberFormat fmt;
  final Function(Account) onAddChild;
  final Function(Account) onLongPress;

  const _AccountTile({
    required this.account,
    required this.allAccounts,
    required this.fmt,
    required this.onAddChild,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final children = allAccounts.where((a) => a.parentId == account.id).toList();
    final balance = account.debitBalance - account.creditBalance;

    if (children.isEmpty && !account.isGroup) {
      return InkWell(
        onLongPress: () => onLongPress(account),
        child: ListTile(
          title: Text(account.name),
          subtitle: Text(account.code, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          leading: const Icon(Icons.insert_drive_file, color: Colors.grey, size: 20),
          trailing: Text(
            '${fmt.format(balance.abs())} ${balance >= 0 ? 'مدين' : 'دائن'}',
            style: TextStyle(
              color: balance >= 0 ? Colors.green : Colors.red,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onLongPress: () => onLongPress(account),
      child: ExpansionTile(
        title: Text(account.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(account.code, style: const TextStyle(fontSize: 11)),
        leading: const Icon(Icons.folder, color: AppColors.primary),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${fmt.format(balance.abs())}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.add_circle_outline, size: 22, color: AppColors.primary),
              onPressed: () => onAddChild(account),
            ),
          ],
        ),
        children: children.map((child) => Padding(
          padding: const EdgeInsets.only(right: 16.0),
          child: _AccountTile(
            account: child, 
            allAccounts: allAccounts, 
            fmt: fmt, 
            onAddChild: onAddChild,
            onLongPress: onLongPress,
          ),
        )).toList(),
      ),
    );
  }
}
