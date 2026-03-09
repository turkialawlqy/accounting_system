import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/database/app_database.dart';
import 'bloc/suppliers_bloc.dart';
import 'supplier_form_page.dart';

class SuppliersPage extends StatefulWidget {
  const SuppliersPage({super.key});

  @override
  State<SuppliersPage> createState() => _SuppliersPageState();
}

class _SuppliersPageState extends State<SuppliersPage> {
  final _searchController = TextEditingController();

  void _navigateToForm({Supplier? supplier}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<SuppliersBloc>(),
          child: SupplierFormPage(supplier: supplier),
        ),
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
              decoration: const InputDecoration(
                hintText: 'بحث...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (q) =>
                  context.read<SuppliersBloc>().add(SearchSuppliers(q)),
            ),
          ),
          Expanded(
            child: BlocBuilder<SuppliersBloc, SuppliersState>(
              builder: (context, state) {
                if (state is SuppliersLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is SuppliersLoaded) {
                  if (state.filtered.isEmpty) {
                    return const Center(child: Text('لا يوجد موردون'));
                  }
                  final fmt = NumberFormat('#,##0.00', 'ar');
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: state.filtered.length,
                    itemBuilder: (_, i) {
                      final s = state.filtered[i];
                      return Card(
                        child: ListTile(
                          onTap: () => _navigateToForm(supplier: s),
                          leading: CircleAvatar(
                            backgroundColor: AppColors.accent.withOpacity(0.15),
                            child: Text(
                              s.name[0],
                              style: const TextStyle(
                                color: AppColors.accent,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(s.name),
                          subtitle: Text(s.phone ?? '—'),
                          trailing: Text(
                            '${fmt.format(s.balance)} ر.س',
                            style: TextStyle(
                              color: s.balance > 0
                                  ? AppColors.danger
                                  : AppColors.saleColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          onLongPress: () => _confirmDelete(s),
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
        onPressed: () => _navigateToForm(),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _confirmDelete(Supplier s) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف ${s.name}؟'),
        content: const Text('هل أنت متأكد من حذف هذا المورد؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
            ),
            onPressed: () {
              context.read<SuppliersBloc>().add(DeleteSupplier(s.id));
              Navigator.pop(ctx);
            },
            child: const Text('حذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
