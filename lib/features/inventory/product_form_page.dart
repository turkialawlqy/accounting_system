import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:drift/drift.dart' as drift;
import '../../core/database/app_database.dart';
import 'bloc/inventory_bloc.dart';

class ProductFormPage extends StatefulWidget {
  final Product? product;
  const ProductFormPage({super.key, this.product});

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  
  late TextEditingController nameCtrl;
  late TextEditingController barcodeCtrl;
  late TextEditingController purchasePriceCtrl;
  late TextEditingController salePriceCtrl;
  
  int? selectedBaseUnitId;
  List<ProductUnitsCompanion> additionalUnits = [];
  
  bool canBeSold = true;
  bool canBePurchased = true;
  bool isRawMaterial = false;
  bool isFinishedGood = false;

  @override
  void initState() {
    super.initState();
    nameCtrl = TextEditingController(text: widget.product?.name);
    barcodeCtrl = TextEditingController(text: widget.product?.barcode);
    purchasePriceCtrl = TextEditingController(text: widget.product?.purchasePrice.toString() ?? '0');
    salePriceCtrl = TextEditingController(text: widget.product?.salePrice.toString() ?? '0');
    
    if (widget.product != null) {
      selectedBaseUnitId = widget.product?.baseUnitId;
      canBeSold = widget.product?.canBeSold ?? true;
      canBePurchased = widget.product?.canBePurchased ?? true;
      isRawMaterial = widget.product?.isRawMaterial ?? false;
      isFinishedGood = widget.product?.isFinishedGood ?? false;
    }
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    barcodeCtrl.dispose();
    purchasePriceCtrl.dispose();
    salePriceCtrl.dispose();
    super.dispose();
  }

  void _showAddUnitDialog() {
    final unitNameCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة وحدة قياس جديدة'),
        content: TextField(
          controller: unitNameCtrl,
          decoration: const InputDecoration(labelText: 'اسم الوحدة (مثلاً: كرتون)'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              if (unitNameCtrl.text.isNotEmpty) {
                context.read<InventoryBloc>().add(AddUnit(name: unitNameCtrl.text));
                Navigator.pop(ctx);
              }
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.product == null ? 'إضافة منتج جديد' : 'تعديل المنتج'),
      ),
      body: BlocBuilder<InventoryBloc, InventoryState>(
        builder: (context, state) {
          List<Unit> availableUnits = [];
          if (state is InventoryLoaded) {
            availableUnits = state.units;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('المعلومات الأساسية'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          TextFormField(
                            controller: nameCtrl,
                            decoration: const InputDecoration(labelText: 'اسم المنتج *', prefixIcon: Icon(Icons.shopping_bag)),
                            validator: (v) => v!.isEmpty ? 'الاسم مطلوب' : null,
                          ),
                          const SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                flex: 2,
                                child: DropdownButtonFormField<int>(
                                  value: selectedBaseUnitId,
                                  decoration: const InputDecoration(labelText: 'الوحدة الأساسية'),
                                  items: availableUnits.map((u) => DropdownMenuItem(value: u.id, child: Text(u.name))).toList(),
                                  onChanged: (v) => setState(() => selectedBaseUnitId = v),
                                  validator: (v) => v == null ? 'مطلوب' : null,
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filledTonal(
                                onPressed: _showAddUnitDialog,
                                icon: const Icon(Icons.add),
                                tooltip: 'إضافة وحدة جديدة',
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: barcodeCtrl,
                            decoration: const InputDecoration(labelText: 'باركود أساسي', prefixIcon: Icon(Icons.qr_code)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildSectionTitle('وحدات التحويل (اختياري)'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        children: [
                          if (additionalUnits.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Text('لا توجد وحدات تحويل مضافة', style: TextStyle(color: Colors.grey, fontSize: 13)),
                            ),
                          ...additionalUnits.asMap().entries.map((entry) {
                            int idx = entry.key;
                            var unit = entry.value;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: DropdownButtonFormField<int>(
                                      value: unit.unitId.present ? unit.unitId.value : null,
                                      decoration: const InputDecoration(labelText: 'إلى وحدة'),
                                      items: availableUnits.map((u) => DropdownMenuItem(value: u.id, child: Text(u.name))).toList(),
                                      onChanged: (v) {
                                        setState(() {
                                          additionalUnits[idx] = additionalUnits[idx].copyWith(unitId: drift.Value(v!));
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextFormField(
                                      decoration: const InputDecoration(labelText: 'تحوي على'),
                                      initialValue: unit.conversionFactor.value.toString(),
                                      keyboardType: TextInputType.number,
                                      onChanged: (v) {
                                        setState(() {
                                          additionalUnits[idx] = additionalUnits[idx].copyWith(
                                            conversionFactor: drift.Value(double.tryParse(v) ?? 1.0),
                                          );
                                        });
                                      },
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                                    onPressed: () => setState(() => additionalUnits.removeAt(idx)),
                                  )
                                ],
                              ),
                            );
                          }),
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                additionalUnits.add(ProductUnitsCompanion(
                                  conversionFactor: const drift.Value(1.0),
                                ));
                              });
                            },
                            icon: const Icon(Icons.add_circle_outline),
                            label: const Text('إضافة وحدة تحويل (درزن، كرتون...)'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildSectionTitle('الأسعار'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: purchasePriceCtrl,
                              decoration: const InputDecoration(labelText: 'سعر الشراء', prefixIcon: Icon(Icons.download)),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: salePriceCtrl,
                              decoration: const InputDecoration(labelText: 'سعر البيع', prefixIcon: Icon(Icons.upload)),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildSectionTitle('خصائص الصنف'),
                  Card(
                    child: Column(
                      children: [
                        CheckboxListTile(
                          title: const Text('قابل للبيع'),
                          value: canBeSold,
                          onChanged: (v) => setState(() => canBeSold = v!),
                        ),
                        CheckboxListTile(
                          title: const Text('مادة خام (للتصنيع)'),
                          subtitle: const Text('تستخدم كمكون في التركيبات'),
                          value: isRawMaterial,
                          onChanged: (v) => setState(() => isRawMaterial = v!),
                        ),
                        CheckboxListTile(
                          title: const Text('منتج نهائي (صنع)'),
                          subtitle: const Text('يتم إنتاجه عبر عملية تصنيع'),
                          value: isFinishedGood,
                          onChanged: (v) => setState(() => isFinishedGood = v!),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _save,
                      child: const Text('حفظ المنتج', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 50),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, right: 4),
      child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
    );
  }

  void _save() {
    if (_formKey.currentState!.validate()) {
      if (widget.product == null) {
        context.read<InventoryBloc>().add(AddProduct(
          name: nameCtrl.text,
          barcode: barcodeCtrl.text.isEmpty ? null : barcodeCtrl.text,
          baseUnitId: selectedBaseUnitId,
          purchasePrice: double.tryParse(purchasePriceCtrl.text) ?? 0,
          salePrice: double.tryParse(salePriceCtrl.text) ?? 0,
          stock: 0, // الرصيد دائما يبدأ بـ 0 ويحدث عبر الفواتير
          minStock: 0,
          canBeSold: canBeSold,
          canBePurchased: canBePurchased,
          isRawMaterial: isRawMaterial,
          isFinishedGood: isFinishedGood,
          units: additionalUnits,
        ));
      } else {
        context.read<InventoryBloc>().add(UpdateProduct(
          widget.product!.copyWith(
            name: nameCtrl.text,
            barcode: drift.Value(barcodeCtrl.text.isEmpty ? null : barcodeCtrl.text),
            baseUnitId: drift.Value(selectedBaseUnitId),
            purchasePrice: double.tryParse(purchasePriceCtrl.text) ?? 0,
            salePrice: double.tryParse(salePriceCtrl.text) ?? 0,
            canBeSold: canBeSold,
            isRawMaterial: isRawMaterial,
            isFinishedGood: isFinishedGood,
          ),
        ));
      }
      Navigator.pop(context);
    }
  }
}
