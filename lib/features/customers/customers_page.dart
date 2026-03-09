import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:drift/drift.dart' as drift;
import '../../core/theme/app_theme.dart';
import '../../core/database/app_database.dart';
import '../../core/services/pdf_service.dart';
import '../reports/ledger_page.dart';
import 'bloc/customers_bloc.dart';
import 'customer_form_page.dart';

class CustomersPage extends StatefulWidget {
  const CustomersPage({super.key});

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  final _searchController = TextEditingController();

  void _navigateToForm({Customer? customer}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<CustomersBloc>(),
          child: CustomerFormPage(customer: customer),
        ),
      ),
    );
  }

  void _showOptions(Customer customer) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.edit, color: Colors.blue),
            title: const Text('تعديل البيانات'),
            onTap: () {
              Navigator.pop(ctx);
              _navigateToForm(customer: customer);
            },
          ),
          ListTile(
            leading: const Icon(Icons.list_alt, color: Colors.purple),
            title: const Text('كشف حساب'),
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(context, MaterialPageRoute(builder: (_) => LedgerPage(initialAccountId: customer.accountId)));
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete, color: Colors.red),
            title: const Text('حذف العميل'),
            onTap: () {
              Navigator.pop(ctx);
              _confirmDelete(customer);
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  void _confirmDelete(Customer customer) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف العميل ${customer.name}؟'),
        content: const Text('هل أنت متأكد؟ لا يمكن حذف عميل لديه حركات مالية سابقة.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              context.read<CustomersBloc>().add(DeleteCustomer(customer.id));
              Navigator.pop(ctx);
            },
            child: const Text('تأكيد الحذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(hintText: 'بحث عن عميل...', prefixIcon: Icon(Icons.search)),
              onChanged: (q) => context.read<CustomersBloc>().add(SearchCustomers(q)),
            ),
          ),
          Expanded(
            child: BlocBuilder<CustomersBloc, CustomersState>(
              builder: (context, state) {
                if (state is CustomersLoading) return const Center(child: CircularProgressIndicator());
                if (state is CustomersLoaded) {
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: state.filtered.length,
                    itemBuilder: (_, i) {
                      final c = state.filtered[i];
                      return Card(
                        child: ListTile(
                          onTap: () => _showOptions(c),
                          leading: CircleAvatar(backgroundColor: AppColors.primary.withOpacity(0.1), child: const Icon(Icons.person, color: AppColors.primary)),
                          title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(c.phone ?? 'بدون هاتف'),
                          trailing: const Icon(Icons.more_vert),
                        ),
                      );
                    },
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'customers_fab',
        onPressed: () => _navigateToForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
