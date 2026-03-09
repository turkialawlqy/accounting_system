import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;
import 'package:drift/drift.dart' as drift;
import '../../core/theme/app_theme.dart';
import '../../core/database/app_database.dart';
import '../../core/di/injection.dart';
import '../inventory/bloc/inventory_bloc.dart';
import 'bloc/manufacturing_bloc.dart';

class ManufacturingPage extends StatefulWidget {
  const ManufacturingPage({super.key});

  @override
  State<ManufacturingPage> createState() => _ManufacturingPageState();
}

class _ManufacturingPageState extends State<ManufacturingPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    context.read<ManufacturingBloc>().add(LoadManufacturingData());
    context.read<InventoryBloc>().add(LoadProducts());
    context.read<InventoryBloc>().add(LoadUnits());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocListener<ManufacturingBloc, ManufacturingState>(
        listener: (context, state) {
          if (state is ManufacturingSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message), backgroundColor: Colors.green));
          }
          if (state is ManufacturingError) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message), backgroundColor: Colors.red));
          }
        },
        child: Column(
          children: [
            Material(
              color: AppColors.primary,
              child: TabBar(
                controller: _tabController,
                indicatorColor: Colors.amber,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                tabs: const [
                  Tab(text: 'أوامر الإنتاج', icon: Icon(Icons.precision_manufacturing)),
                  Tab(text: 'التركيبات (BOM)', icon: Icon(Icons.receipt_long)),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  const _ProductionOrdersTab(),
                  const _BomsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (_tabController.index == 0) {
            _showCreateOrderDialog(context);
          } else {
            _showCreateBomDialog(context);
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showCreateBomDialog(BuildContext context, {Bom? bom}) {
    showDialog(
      context: context,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<ManufacturingBloc>()),
          BlocProvider.value(value: context.read<InventoryBloc>()),
        ],
        child: _CreateBomDialog(bom: bom),
      ),
    );
  }

  void _showCreateOrderDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<ManufacturingBloc>()),
          BlocProvider.value(value: context.read<InventoryBloc>()),
        ],
        child: const _CreateOrderDialog(),
      ),
    );
  }
}

class _ProductionOrdersTab extends StatelessWidget {
  const _ProductionOrdersTab();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ManufacturingBloc, ManufacturingState>(
      builder: (context, state) {
        if (state is ManufacturingLoading) return const Center(child: CircularProgressIndicator());
        if (state is ManufacturingLoaded) {
          if (state.orders.isEmpty) return const Center(child: Text('لا يوجد أوامر إنتاج'));
          return ListView.builder(
            itemCount: state.orders.length,
            itemBuilder: (context, index) {
              final order = state.orders[index];
              final double progress = order.quantityToProduce > 0 
                  ? (order.quantityProduced / order.quantityToProduce) 
                  : 0;

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 80,
                        height: 50,
                        child: CustomPaint(
                          painter: _GaugePainter(progress: progress),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 15.0),
                              child: Text(
                                '${(progress * 100).toInt()}%',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'أمر إنتاج: ${order.orderNumber}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'المطلوب: ${order.quantityToProduce} | المنجز: ${order.quantityProduced}',
                              style: TextStyle(color: Colors.grey[700], fontSize: 13),
                            ),
                            Text(
                              'الحالة: ${order.status == 'completed' ? 'مكتمل' : 'قيد التنفيذ'}',
                              style: TextStyle(
                                color: order.status == 'completed' ? Colors.green : Colors.orange,
                                fontWeight: FontWeight.w500,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          if (order.status == 'pending')
                            IconButton.filledTonal(
                              onPressed: () => _showCompleteQtyDialog(context, order),
                              icon: const Icon(Icons.add_task),
                              tooltip: 'إدخال إنتاج',
                            ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () => _confirmDeleteOrder(context, order.id),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        }
        return const SizedBox();
      },
    );
  }

  void _showCompleteQtyDialog(BuildContext context, ProductionOrder order) {
    final remaining = order.quantityToProduce - order.quantityProduced;
    final ctrl = TextEditingController(text: remaining.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إكمال كمية إنتاج'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الكمية المتبقية: $remaining'),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'الكمية المنجزة حالياً', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              final qty = double.tryParse(ctrl.text) ?? 0;
              if (qty > 0 && qty <= remaining) {
                context.read<ManufacturingBloc>().add(CompleteProductionOrder(order.id, producedQty: qty));
                Navigator.pop(ctx);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الكمية غير صحيحة')));
              }
            },
            child: const Text('تأكيد الإنجاز'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteOrder(BuildContext context, int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف أمر الإنتاج'),
        content: const Text('هل أنت متأكد من حذف هذا الأمر؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(
            onPressed: () {
              context.read<ManufacturingBloc>().add(DeleteProductionOrder(id));
              Navigator.pop(ctx);
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double progress;
  _GaugePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = size.width / 2;
    const strokeWidth = 10.0;

    final bgPaint = Paint()
      ..color = Colors.grey[200]!
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi,
      math.pi,
      false,
      bgPaint,
    );

    final progressPaint = Paint()
      ..color = progress >= 1.0 ? Colors.green : AppColors.primary
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi,
      math.pi * progress.clamp(0.0, 1.0),
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _BomsTab extends StatelessWidget {
  const _BomsTab();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ManufacturingBloc, ManufacturingState>(
      builder: (context, state) {
        if (state is ManufacturingLoaded) {
          if (state.boms.isEmpty) return const Center(child: Text('لا يوجد تركيبات معرفة'));
          return ListView.builder(
            itemCount: state.boms.length,
            itemBuilder: (context, index) {
              final bom = state.boms[index];
              return _BomCard(bom: bom);
            },
          );
        }
        return const Center(child: CircularProgressIndicator());
      },
    );
  }
}

class _BomCard extends StatefulWidget {
  final Bom bom;
  const _BomCard({required this.bom});

  @override
  State<_BomCard> createState() => _BomCardState();
}

class _BomCardState extends State<_BomCard> {
  bool _expanded = false;
  List<BomItem> _items = [];
  double _totalCost = 0;
  bool _loading = false;

  Future<void> _loadDetails() async {
    if (_items.isNotEmpty) return;
    setState(() => _loading = true);
    final repo = context.read<ManufacturingBloc>().repository;
    final items = await repo.getBomItemsOnly(widget.bom.id);
    
    double cost = 0;
    final invState = context.read<InventoryBloc>().state;
    if (invState is InventoryLoaded) {
      for (var item in items) {
        final product = invState.products.firstWhere((p) => p.id == item.materialId, orElse: () => invState.products.first);
        cost += (product.averageCost * item.quantity);
      }
    }
    
    setState(() {
      _items = items;
      _totalCost = cost;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ExpansionTile(
        onExpansionChanged: (val) {
          if (val) _loadDetails();
          setState(() => _expanded = val);
        },
        leading: const Icon(Icons.auto_awesome, color: Colors.purple),
        title: Text(widget.bom.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: BlocBuilder<InventoryBloc, InventoryState>(
          builder: (context, state) {
            if (state is InventoryLoaded) {
              final product = state.products.firstWhere((p) => p.id == widget.bom.productId);
              return Text('المنتج النهائي: ${product.name}');
            }
            return const SizedBox();
          },
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_totalCost > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(8)),
                child: Text(
                  'التكلفة: ${NumberFormat('#,##0.00').format(_totalCost)} ر.س',
                  style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
              onPressed: () => _showEditBomDialog(context, widget.bom),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red, size: 20),
              onPressed: () => _confirmDeleteBom(context, widget.bom.id),
            ),
          ],
        ),
        children: [
          if (_loading) 
            const Padding(padding: EdgeInsets.all(8.0), child: LinearProgressIndicator()),
          if (_items.isNotEmpty)
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _items.length,
              itemBuilder: (context, idx) {
                final item = _items[idx];
                return BlocBuilder<InventoryBloc, InventoryState>(
                  builder: (context, state) {
                    if (state is InventoryLoaded) {
                      final product = state.products.firstWhere((p) => p.id == item.materialId);
                      final itemCost = product.averageCost * item.quantity;
                      return ListTile(
                        dense: true,
                        title: Text(product.name),
                        subtitle: Text('الكمية: ${item.quantity}'),
                        trailing: Text('${NumberFormat('#,##0.00').format(itemCost)} ر.س'),
                      );
                    }
                    return const SizedBox();
                  },
                );
              },
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  void _showEditBomDialog(BuildContext context, Bom bom) {
    showDialog(
      context: context,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<ManufacturingBloc>()),
          BlocProvider.value(value: context.read<InventoryBloc>()),
        ],
        child: _CreateBomDialog(bom: bom),
      ),
    );
  }

  void _confirmDeleteBom(BuildContext context, int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف التركيبة'),
        content: const Text('هل أنت متأكد من حذف هذه التركيبة؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(
            onPressed: () {
              context.read<ManufacturingBloc>().add(DeleteBom(id));
              Navigator.pop(ctx);
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _CreateBomDialog extends StatefulWidget {
  final Bom? bom;
  const _CreateBomDialog({this.bom});
  @override
  State<_CreateBomDialog> createState() => _CreateBomDialogState();
}

class _CreateBomDialogState extends State<_CreateBomDialog> {
  int? _selectedProductId;
  final _nameCtrl = TextEditingController();
  List<BomItemsCompanion> _items = [];

  @override
  void initState() {
    super.initState();
    if (widget.bom != null) {
      _nameCtrl.text = widget.bom!.name;
      _selectedProductId = widget.bom!.productId;
      _loadBomItems();
    }
  }

  Future<void> _loadBomItems() async {
    try {
      final repo = context.read<ManufacturingBloc>().repository;
      final items = await repo.getBomItemsOnly(widget.bom!.id);
      if (mounted) {
        setState(() {
          _items = items.map((item) => BomItemsCompanion(
            materialId: drift.Value(item.materialId),
            quantity: drift.Value(item.quantity),
            unitId: drift.Value(item.unitId),
          )).toList();
        });
      }
    } catch (e) {
      debugPrint('Error loading BOM items: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.bom == null ? 'تعريف تركيبة جديدة' : 'تعديل تركيبة'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'اسم التركيبة')),
              BlocBuilder<InventoryBloc, InventoryState>(
                builder: (context, state) {
                  if (state is InventoryLoaded) {
                    final finishedGoods = state.products.where((p) => p.isFinishedGood).toList();
                    return DropdownButtonFormField<int>(
                      value: _selectedProductId,
                      items: finishedGoods.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))).toList(),
                      onChanged: (v) => setState(() => _selectedProductId = v),
                      decoration: const InputDecoration(labelText: 'المنتج النهائي'),
                    );
                  }
                  return const SizedBox();
                },
              ),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('المكونات (المواد الخام)', style: TextStyle(fontWeight: FontWeight.bold)),
                  TextButton.icon(onPressed: () => _addMaterial(context), icon: const Icon(Icons.add), label: const Text('إضافة')),
                ],
              ),
              if (_items.isEmpty) const Padding(padding: EdgeInsets.all(8.0), child: Text('لا توجد مكونات بعد')),
              ..._items.asMap().entries.map((entry) {
                final idx = entry.key;
                final it = entry.value;
                return BlocBuilder<InventoryBloc, InventoryState>(
                  builder: (context, state) {
                    String matName = 'مكون #${it.materialId.value}';
                    String unitName = '';
                    if (state is InventoryLoaded) {
                      final p = state.products.where((p) => p.id == it.materialId.value).firstOrNull;
                      if (p != null) matName = p.name;
                      
                      if (it.unitId.value != null) {
                         final u = state.units.where((u) => u.id == it.unitId.value).firstOrNull;
                         if (u != null) unitName = u.name;
                      }
                    }
                    return ListTile(
                      title: Text(matName),
                      subtitle: Text('الكمية: ${it.quantity.value} $unitName'),
                      trailing: IconButton(
                        icon: const Icon(Icons.remove_circle, color: Colors.red),
                        onPressed: () => setState(() => _items.removeAt(idx)),
                      ),
                    );
                  },
                );
              }),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: () {
            if (_selectedProductId != null && _nameCtrl.text.isNotEmpty) {
              if (widget.bom == null) {
                context.read<ManufacturingBloc>().add(CreateBom(
                  name: _nameCtrl.text,
                  productId: _selectedProductId!,
                  items: _items,
                ));
              } else {
                context.read<ManufacturingBloc>().add(UpdateBom(
                  id: widget.bom!.id,
                  name: _nameCtrl.text,
                  productId: _selectedProductId!,
                  items: _items,
                ));
              }
              Navigator.pop(context);
            }
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }

  void _addMaterial(BuildContext context) {
    int? matId;
    int? unitId;
    double qty = 1;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة مكون'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
             BlocBuilder<InventoryBloc, InventoryState>(
              builder: (context, state) {
                if (state is InventoryLoaded) {
                  final rawMaterials = state.products.where((p) => p.isRawMaterial).toList();
                  return Column(
                    children: [
                      DropdownButtonFormField<int>(
                        items: rawMaterials.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))).toList(),
                        onChanged: (v) => matId = v,
                        decoration: const InputDecoration(labelText: 'المادة الخام'),
                      ),
                      DropdownButtonFormField<int>(
                        items: state.units.map((u) => DropdownMenuItem(value: u.id, child: Text(u.name))).toList(),
                        onChanged: (v) => unitId = v,
                        decoration: const InputDecoration(labelText: 'الوحدة'),
                      ),
                    ],
                  );
                }
                return const SizedBox();
              },
            ),
            TextField(keyboardType: TextInputType.number, onChanged: (v) => qty = double.tryParse(v) ?? 1, decoration: const InputDecoration(labelText: 'الكمية المطلوبة')),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              if (matId != null) {
                setState(() => _items.add(BomItemsCompanion(
                  materialId: drift.Value(matId!), 
                  quantity: drift.Value(qty),
                  unitId: drift.Value(unitId),
                )));
                Navigator.pop(ctx);
              }
            },
            child: const Text('إضافة'),
          )
        ],
      ),
    );
  }
}

class _CreateOrderDialog extends StatefulWidget {
  const _CreateOrderDialog();
  @override
  State<_CreateOrderDialog> createState() => _CreateOrderDialogState();
}

class _CreateOrderDialogState extends State<_CreateOrderDialog> {
  int? _selectedBomId;
  int? _selectedUnitId;
  double _qty = 1;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('إنشاء أمر إنتاج جديد'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BlocBuilder<ManufacturingBloc, ManufacturingState>(
            builder: (context, state) {
              if (state is ManufacturingLoaded) {
                return DropdownButtonFormField<int>(
                  value: _selectedBomId,
                  items: state.boms.map((b) => DropdownMenuItem(value: b.id, child: Text(b.name))).toList(),
                  onChanged: (v) => setState(() => _selectedBomId = v),
                  decoration: const InputDecoration(labelText: 'اختر التركيبة (BOM)'),
                );
              }
              return const SizedBox();
            },
          ),
          BlocBuilder<InventoryBloc, InventoryState>(
            builder: (context, state) {
              if (state is InventoryLoaded) {
                return DropdownButtonFormField<int>(
                  value: _selectedUnitId,
                  items: state.units.map((u) => DropdownMenuItem(value: u.id, child: Text(u.name))).toList(),
                  onChanged: (v) => setState(() => _selectedUnitId = v),
                  decoration: const InputDecoration(labelText: 'الوحدة المنتجة'),
                );
              }
              return const SizedBox();
            },
          ),
          TextField(
            keyboardType: TextInputType.number,
            onChanged: (v) => _qty = double.tryParse(v) ?? 1,
            decoration: const InputDecoration(labelText: 'الكمية المراد إنتاجها'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: () {
            if (_selectedBomId != null) {
              final state = context.read<ManufacturingBloc>().state as ManufacturingLoaded;
              final bom = state.boms.firstWhere((b) => b.id == _selectedBomId);
              context.read<ManufacturingBloc>().add(CreateProductionOrder(
                bomId: _selectedBomId!,
                productId: bom.productId,
                quantity: _qty,
                unitId: _selectedUnitId,
              ));
              Navigator.pop(context);
            }
          },
          child: const Text('بدء الإنتاج'),
        ),
      ],
    );
  }
}
