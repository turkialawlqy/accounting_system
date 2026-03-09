import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/injection.dart';
import 'bloc/vouchers_bloc.dart';
import '../accounts/bloc/accounts_bloc.dart';

class VouchersPage extends StatelessWidget {
  const VouchersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<VouchersBloc>()..add(LoadVouchers())),
        BlocProvider(create: (_) => sl<AccountsBloc>()..add(LoadAccounts())),
      ],
      child: const _VouchersView(),
    );
  }
}

class _VouchersView extends StatelessWidget {
  const _VouchersView();

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00', 'ar');
    final dateFmt = DateFormat('yyyy-MM-dd HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('سندات القبض والصرف'),
      ),
      body: BlocBuilder<VouchersBloc, VouchersState>(
        builder: (context, state) {
          if (state is VouchersLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is VouchersLoaded) {
            if (state.vouchers.isEmpty) {
              return const Center(child: Text('لا توجد سندات بعد'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: state.vouchers.length,
              itemBuilder: (context, index) {
                final v = state.vouchers[index];
                final isReceipt = v.type == 'receipt';
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: (isReceipt ? AppColors.saleColor : AppColors.danger).withOpacity(0.1),
                      child: Icon(
                        isReceipt ? Icons.arrow_downward : Icons.arrow_upward,
                        color: isReceipt ? AppColors.saleColor : AppColors.danger,
                      ),
                    ),
                    title: Text(v.voucherNumber),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(v.description ?? ''),
                        Text(dateFmt.format(v.date), style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                    trailing: Text(
                      '${fmt.format(v.amount)} ر.س',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isReceipt ? AppColors.saleColor : AppColors.danger,
                      ),
                    ),
                  ),
                );
              },
            );
          }
          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.extended(
            heroTag: 'receipt_btn', // تغيير الـ Tag لمنع الخطأ
            onPressed: () => _showVoucherDialog(context, 'receipt'),
            label: const Text('سند قبض'),
            icon: const Icon(Icons.add),
            backgroundColor: AppColors.saleColor,
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'payment_btn', // تغيير الـ Tag لمنع الخطأ
            onPressed: () => _showVoucherDialog(context, 'payment'),
            label: const Text('سند صرف'),
            icon: const Icon(Icons.remove),
            backgroundColor: AppColors.danger,
          ),
        ],
      ),
    );
  }

  void _showVoucherDialog(BuildContext parentContext, String type) {
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    int? selectedAccountId;
    int? selectedTreasuryId;
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: parentContext,
      builder: (ctx) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: parentContext.read<AccountsBloc>()),
          BlocProvider.value(value: parentContext.read<VouchersBloc>()),
        ],
        child: StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: Text(type == 'receipt' ? 'إنشاء سند قبض' : 'إنشاء سند صرف'),
            content: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BlocBuilder<AccountsBloc, AccountsState>(
                      builder: (context, state) {
                        if (state is AccountsLoaded) {
                          final subAccounts = state.accounts.where((a) => !a.isGroup).toList();
                          return Column(
                            children: [
                              DropdownButtonFormField<int>(
                                decoration: const InputDecoration(labelText: 'من/إلى حساب'),
                                items: subAccounts.map((a) => DropdownMenuItem(
                                  value: a.id,
                                  child: Text('${a.code} - ${a.name}'),
                                )).toList(),
                                onChanged: (v) => selectedAccountId = v,
                                validator: (v) => v == null ? 'مطلوب' : null,
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<int>(
                                decoration: const InputDecoration(labelText: 'حساب الخزينة/البنك'),
                                items: subAccounts.where((a) => a.code.startsWith('1101')).map((a) => DropdownMenuItem(
                                  value: a.id,
                                  child: Text(a.name),
                                )).toList(),
                                onChanged: (v) => selectedTreasuryId = v,
                                validator: (v) => v == null ? 'مطلوب' : null,
                              ),
                            ],
                          );
                        }
                        return const Center(child: CircularProgressIndicator());
                      },
                    ),
                    TextFormField(
                      controller: amountCtrl,
                      decoration: const InputDecoration(labelText: 'المبلغ'),
                      keyboardType: TextInputType.number,
                      validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                    ),
                    TextFormField(
                      controller: descCtrl,
                      decoration: const InputDecoration(labelText: 'البيان/الوصف'),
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
                    context.read<VouchersBloc>().add(CreateVoucher(
                      type: type,
                      accountId: selectedAccountId!,
                      treasuryAccountId: selectedTreasuryId!,
                      amount: double.parse(amountCtrl.text),
                      description: descCtrl.text,
                    ));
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
}
