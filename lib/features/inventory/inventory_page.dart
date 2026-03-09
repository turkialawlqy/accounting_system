import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:drift/drift.dart' as drift;
import '../../core/theme/app_theme.dart';
import '../../core/database/app_database.dart';
import 'bloc/inventory_bloc.dart';
import 'product_form_page.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  final _searchController = TextEditingController();

  void _navigateToForm({Product? product}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<InventoryBloc>(),
          child: ProductFormPage(product: product),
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
                hintText: 'بحث بالاسم أو الباركود...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (q) => context.read<InventoryBloc>().add(SearchProducts(q)),
            ),
          ),
          Expanded(
            child: BlocBuilder<InventoryBloc, InventoryState>(
              builder: (context, state) {
                if (state is InventoryLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is InventoryLoaded) {
                  if (state.filtered.isEmpty) {
                    return const Center(child: Text('لا يوجد منتجات'));
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: state.filtered.length,
                    itemBuilder: (_, i) {
                      final p = state.filtered[i];
                      final isLow = p.stock <= p.minStock;
                      
                      final baseUnit = state.units.any((u) => u.id == p.baseUnitId)
                          ? state.units.firstWhere((u) => u.id == p.baseUnitId).name
                          : 'قطعة';

                      return Card(
                        child: ListTile(
                          onTap: () => _navigateToForm(product: p),
                          leading: CircleAvatar(
                            backgroundColor: p.isFinishedGood 
                                ? Colors.purple.withOpacity(0.1) 
                                : (p.isRawMaterial ? Colors.orange.withOpacity(0.1) : Colors.blue.withOpacity(0.1)),
                            child: Icon(
                              p.isFinishedGood ? Icons.precision_manufacturing : (p.isRawMaterial ? Icons.category : Icons.inventory_2),
                              color: p.isFinishedGood ? Colors.purple : (p.isRawMaterial ? Colors.orange : Colors.blue),
                            ),
                          ),
                          title: Text(p.name),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('شراء: ${p.purchasePrice} | بيع: ${p.salePrice} ر.س'),
                              if (p.barcode != null) Text('باركود: ${p.barcode}', style: const TextStyle(fontSize: 11)),
                            ],
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('${p.stock} $baseUnit', style: TextStyle(fontWeight: FontWeight.bold, color: isLow ? Colors.red : Colors.black)),
                              if (isLow) const Text('منخفض', style: TextStyle(fontSize: 11, color: Colors.red)),
                            ],
                          ),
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
        heroTag: 'inventory_fab',
        onPressed: () => _navigateToForm(),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
