import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' as intl;
import 'package:drift/drift.dart' show TypedResult;
import '../../core/theme/app_theme.dart';
import '../../core/database/app_database.dart';
import '../../core/services/pdf_service.dart';
import '../../core/di/injection.dart';
import '../../core/repositories/products_repository.dart';
import '../customers/bloc/customers_bloc.dart';
import '../invoices/bloc/sale_invoice_bloc.dart';
import '../inventory/bloc/inventory_bloc.dart';
import '../dashboard/bloc/settings_bloc.dart';

class SaleInvoicesPage extends StatelessWidget {
  const SaleInvoicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SaleInvoiceBloc, SaleInvoiceState>(
      listener: (context, state) {
        if (state is SaleInvoiceSaved) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم حفظ الفاتورة ${state.invoiceNumber}'),
              backgroundColor: AppColors.saleColor,
            ),
          );
          context.read<SaleInvoiceBloc>().add(LoadSaleInvoices());
        }
        if (state is SaleInvoiceError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: Colors.red),
          );
        }
      },
      builder: (context, state) {
        return Scaffold(
          body: state is SaleInvoiceLoading
              ? const Center(child: CircularProgressIndicator())
              : state is SaleInvoiceCartState
                  ? (state.invoices.isEmpty
                      ? const Center(child: Text('لا يوجد فواتير مبيعات'))
                      : ListView.builder(
                          itemCount: state.invoices.length,
                          itemBuilder: (_, i) {
                            final inv = state.invoices[i];
                            return _InvoiceListTile(invoice: inv);
                          },
                        ))
                  : const SizedBox.shrink(),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _showAddInvoiceDialog(context),
            backgroundColor: AppColors.saleColor,
            child: const Icon(Icons.add, color: Colors.white),
          ),
        );
      },
    );
  }

  void _showAddInvoiceDialog(BuildContext context) {
    final discountCtrl = TextEditingController(text: '0');
    final paidCtrl = TextEditingController(text: '0');
    int? selectedCustomerId;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          final state = context.watch<SaleInvoiceBloc>().state;
          final custState = context.watch<CustomersBloc>().state;
          final invState = context.watch<InventoryBloc>().state;

          if (state is! SaleInvoiceCartState) return const SizedBox.shrink();

          return Container(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 16, right: 16, top: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('إنشاء فاتورة مبيعات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Divider(),
                if (custState is CustomersLoaded)
                  DropdownButtonFormField<int>(
                    value: selectedCustomerId,
                    decoration: const InputDecoration(labelText: 'العميل'),
                    items: custState.customers.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                    onChanged: (v) => setState(() => selectedCustomerId = v),
                  ),
                const SizedBox(height: 10),
                if (invState is InventoryLoaded)
                  Autocomplete<Product>(
                    displayStringForOption: (p) => p.name,
                    optionsBuilder: (textValue) {
                      if (textValue.text.isEmpty) return const Iterable<Product>.empty();
                      return invState.products.where((p) => p.name.contains(textValue.text) || (p.barcode?.contains(textValue.text) ?? false));
                    },
                    onSelected: (p) {
                      context.read<SaleInvoiceBloc>().add(AddItemToCart(InvoiceItemDraft(
                        productId: p.id,
                        productName: p.name,
                        price: p.salePrice,
                        quantity: 1,
                      )));
                    },
                    fieldViewBuilder: (context,controller, focusNode, onFieldSubmitted) {
                      return TextField(
                        controller: controller,
                        focusNode: focusNode,
                        decoration: const InputDecoration(
                          hintText: 'ابحث عن منتج بالاسم أو الباركود...',
                          prefixIcon: Icon(Icons.search),
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 200,
                  child: ListView.builder(
                    itemCount: state.items.length,
                    itemBuilder: (_, i) {
                      final item = state.items[i];
                      return ListTile(
                        title: Text(item.productName),
                        subtitle: Text('${item.quantity} × ${item.price} = ${item.total} (${item.unitName})'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => context.read<SaleInvoiceBloc>().add(RemoveItemFromCart(i)),
                        ),
                        onTap: () => _editItemDialog(context, i, item),
                      );
                    },
                  ),
                ),
                const Divider(),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: discountCtrl,
                        decoration: const InputDecoration(labelText: 'الخصم'),
                        keyboardType: TextInputType.number,
                        onChanged: (v) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: paidCtrl,
                        decoration: const InputDecoration(labelText: 'المدفوع'),
                        keyboardType: TextInputType.number,
                        onChanged: (v) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text('الإجمالي: ${state.subtotal} | الضريبة: ${state.calculatedTax.toStringAsFixed(2)} | الصافي: ${(state.subtotal - (double.tryParse(discountCtrl.text) ?? 0) + state.calculatedTax).toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () {
                    context.read<SaleInvoiceBloc>().add(SaveSaleInvoice(
                      customerId: selectedCustomerId,
                      discount: double.tryParse(discountCtrl.text) ?? 0,
                      tax: state.calculatedTax,
                      paid: double.tryParse(paidCtrl.text) ?? 0,
                    ));
                    Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.saleColor, minimumSize: const Size(double.infinity, 45)),
                  child: const Text('حفظ الفاتورة', style: TextStyle(color: Colors.white)),
                ),
                const SizedBox(height: 10),
              ],
            ),
          );
        },
      ),
    );
  }

  void _editItemDialog(BuildContext context, int index, InvoiceItemDraft item) {
    final qtyCtrl = TextEditingController(text: item.quantity.toString());
    final priceCtrl = TextEditingController(text: item.price.toString());
    final discCtrl = TextEditingController(text: item.discount.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تعديل: ${item.productName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FutureBuilder<List<TypedResult>>(
              future: sl<ProductsRepository>().getProductUnitsWithNames(item.productId),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CircularProgressIndicator();
                final units = snapshot.data!;
                
                final state = context.watch<InventoryBloc>().state;
                Unit? baseUnit;
                if (state is InventoryLoaded) {
                  final p = state.products.firstWhere((p) => p.id == item.productId);
                  baseUnit = state.units.firstWhere((u) => u.id == p.baseUnitId, 
                      orElse: () => Unit(id: 0, name: 'قطعة', code: 'PC'));
                }

                return DropdownButtonFormField<int>(
                  value: item.unitId,
                  decoration: const InputDecoration(labelText: 'الوحدة'),
                  items: [
                    if (baseUnit != null)
                      DropdownMenuItem(value: null, child: Text('${baseUnit.name} (أساسية)')),
                    ...units.map((row) {
                      final pu = row.readTable(sl<AppDatabase>().productUnits);
                      final u = row.readTable(sl<AppDatabase>().units);
                      return DropdownMenuItem(value: pu.unitId, child: Text(u.name));
                    }),
                  ],
                  onChanged: (v) {
                    double factor = 1.0;
                    String uName = 'قطعة';
                    if (v != null) {
                      final selectedRow = units.firstWhere((r) => r.readTable(sl<AppDatabase>().productUnits).unitId == v);
                      factor = selectedRow.readTable(sl<AppDatabase>().productUnits).conversionFactor;
                      uName = selectedRow.readTable(sl<AppDatabase>().units).name;
                    } else if (baseUnit != null) {
                      uName = baseUnit.name;
                    }

                    context.read<SaleInvoiceBloc>().add(UpdateCartItem(
                      index,
                      item.copyWith(unitId: v, conversionFactor: factor, unitName: uName),
                    ));
                    Navigator.pop(ctx);
                    _editItemDialog(context, index, item.copyWith(unitId: v, conversionFactor: factor, unitName: uName));
                  },
                );
              },
            ),
            TextField(controller: qtyCtrl, decoration: const InputDecoration(labelText: 'الكمية'), keyboardType: TextInputType.number),
            TextField(controller: priceCtrl, decoration: const InputDecoration(labelText: 'سعر الوحدة'), keyboardType: TextInputType.number),
            TextField(controller: discCtrl, decoration: const InputDecoration(labelText: 'خصم البند'), keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              context.read<SaleInvoiceBloc>().add(UpdateCartItem(
                index,
                item.copyWith(
                  quantity: double.tryParse(qtyCtrl.text) ?? 1,
                  price: double.tryParse(priceCtrl.text) ?? 0,
                  discount: double.tryParse(discCtrl.text) ?? 0,
                ),
              ));
              Navigator.pop(ctx);
            },
            child: const Text('تحديث'),
          ),
        ],
      ),
    );
  }
}

class _InvoiceListTile extends StatelessWidget {
  final SaleInvoice invoice;
  const _InvoiceListTile({required this.invoice});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Customer?>(
      future: invoice.customerId != null 
          ? sl<AppDatabase>().customersDao.getCustomerById(invoice.customerId!) 
          : Future.value(null),
      builder: (context, snapshot) {
        final customerName = snapshot.data?.name ?? (invoice.customerId == null ? 'نقدي' : 'عميل #${invoice.customerId}');
        
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.saleColor,
              child: Icon(Icons.receipt_long, color: Colors.white),
            ),
            title: Text('فاتورة رقم: ${invoice.invoiceNumber}'),
            subtitle: Text('التاريخ: ${intl.DateFormat('yyyy-MM-dd').format(invoice.date)} | العميل: $customerName'),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${invoice.total} ر.س', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.saleColor)),
                Text(
                  invoice.status, 
                  style: TextStyle(
                    fontSize: 10, 
                    color: invoice.status == 'مدفوعة' ? Colors.green : (invoice.status == 'آجلة' ? Colors.red : Colors.orange)
                  )
                ),
              ],
            ),
            onTap: () => _showInvoiceDetails(context, invoice, snapshot.data),
          ),
        );
      }
    );
  }

  void _showInvoiceDetails(BuildContext context, SaleInvoice invoice, Customer? customer) async {
    final items = await sl<AppDatabase>().invoicesDao.getSaleInvoiceItemsWithProducts(invoice.id);
    
    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تفاصيل فاتورة ${invoice.invoiceNumber}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('العميل: ${customer?.name ?? 'نقدي'}'),
            Text('التاريخ: ${intl.DateFormat('yyyy-MM-dd HH:mm').format(invoice.date)}'),
            const Divider(),
            ...items.map((row) {
              final item = row.readTable(sl<AppDatabase>().saleInvoiceItems);
              final product = row.readTable(sl<AppDatabase>().products);
              return Text('${product.name} : ${item.quantity} × ${item.price} = ${item.total}');
            }),
            const Divider(),
            Text('الخصم: ${invoice.discount}'),
            Text('الضريبة: ${invoice.tax}'),
            Text('الإجمالي النهائي: ${invoice.total}', style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton.icon(
            onPressed: () async {
              await PdfService.generateInvoicePdf(
                invoice: invoice,
                items: items,
                customer: customer,
              );
            },
            icon: const Icon(Icons.print),
            label: const Text('طباعة PDF'),
          ),
        ],
      ),
    );
  }
}
