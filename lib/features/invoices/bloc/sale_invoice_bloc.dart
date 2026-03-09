import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/repositories/invoices_repository.dart';
import '../../../core/di/injection.dart';

// ── Invoice Item Model ──
class InvoiceItemDraft extends Equatable {
  final int productId;
  final String productName;
  final int? unitId;
  final String unitName;
  final double conversionFactor;
  final double quantity;
  final double price;
  final double discount;

  const InvoiceItemDraft({
    required this.productId,
    required this.productName,
    this.unitId,
    this.unitName = 'قطعة',
    this.conversionFactor = 1.0,
    required this.quantity,
    required this.price,
    this.discount = 0,
  });

  double get total => (price * quantity) - discount;

  InvoiceItemDraft copyWith({
    int? unitId,
    String? unitName,
    double? conversionFactor,
    double? quantity,
    double? price,
    double? discount,
  }) =>
      InvoiceItemDraft(
        productId: productId,
        productName: productName,
        unitId: unitId ?? this.unitId,
        unitName: unitName ?? this.unitName,
        conversionFactor: conversionFactor ?? this.conversionFactor,
        quantity: quantity ?? this.quantity,
        price: price ?? this.price,
        discount: discount ?? this.discount,
      );

  @override
  List<Object?> get props => [productId, productName, unitId, unitName, conversionFactor, quantity, price, discount];
}

// ── Events ──
abstract class SaleInvoiceEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadSaleInvoices extends SaleInvoiceEvent {}

class AddItemToCart extends SaleInvoiceEvent {
  final InvoiceItemDraft item;
  AddItemToCart(this.item);
  @override
  List<Object?> get props => [item];
}

class RemoveItemFromCart extends SaleInvoiceEvent {
  final int index;
  RemoveItemFromCart(this.index);
  @override
  List<Object?> get props => [index];
}

class UpdateCartItem extends SaleInvoiceEvent {
  final int index;
  final InvoiceItemDraft item;
  UpdateCartItem(this.index, this.item);
  @override
  List<Object?> get props => [index, item];
}

class ClearCart extends SaleInvoiceEvent {}

class SaveSaleInvoice extends SaleInvoiceEvent {
  final int? customerId;
  final double discount;
  final double tax;
  final double paid;
  final String? notes;
  SaveSaleInvoice({
    this.customerId,
    this.discount = 0,
    this.tax = 0,
    required this.paid,
    this.notes,
  });
  @override
  List<Object?> get props => [customerId, discount, tax, paid, notes];
}

// ── States ──
abstract class SaleInvoiceState extends Equatable {
  @override
  List<Object?> get props => [];
}

class SaleInvoiceInitial extends SaleInvoiceState {}
class SaleInvoiceLoading extends SaleInvoiceState {}

class SaleInvoiceCartState extends SaleInvoiceState {
  final List<InvoiceItemDraft> items;
  final List<SaleInvoice> invoices;
  final double vatRate;
  final bool vatEnabled;

  SaleInvoiceCartState({
    required this.items,
    required this.invoices,
    this.vatRate = 0,
    this.vatEnabled = false,
  });

  double get subtotal => items.fold(0.0, (sum, item) => sum + item.total);
  
  double get calculatedTax => vatEnabled ? (subtotal * (vatRate / 100)) : 0.0;

  @override
  List<Object?> get props => [items, invoices, vatRate, vatEnabled, DateTime.now().millisecondsSinceEpoch];
}

class SaleInvoiceSaved extends SaleInvoiceState {
  final String invoiceNumber;
  SaleInvoiceSaved(this.invoiceNumber);
  @override
  List<Object?> get props => [invoiceNumber];
}

class SaleInvoiceError extends SaleInvoiceState {
  final String message;
  SaleInvoiceError(this.message);
  @override
  List<Object?> get props => [message];
}

// ── BLoC ──
class SaleInvoiceBloc extends Bloc<SaleInvoiceEvent, SaleInvoiceState> {
  final InvoicesRepository repository;
  List<InvoiceItemDraft> _cart = [];
  List<SaleInvoice> _invoices = [];
  double _vatRate = 15.0;
  bool _vatEnabled = true;

  SaleInvoiceBloc(this.repository) : super(SaleInvoiceInitial()) {
    on<LoadSaleInvoices>(_onLoad);
    on<AddItemToCart>(_onAddItem);
    on<RemoveItemFromCart>(_onRemoveItem);
    on<UpdateCartItem>(_onUpdateItem);
    on<ClearCart>(_onClearCart);
    on<SaveSaleInvoice>(_onSave);
  }

  Future<void> _onLoad(LoadSaleInvoices event, Emitter<SaleInvoiceState> emit) async {
    emit(SaleInvoiceLoading());
    try {
      final settings = await sl<AppDatabase>().settingsDao.getSettings();
      _vatRate = settings?.vatRate ?? 15.0;
      _vatEnabled = settings?.vatEnabled ?? true;
      
      _invoices = await repository.getAllSaleInvoices();
      emit(SaleInvoiceCartState(
        items: List.from(_cart), 
        invoices: List.from(_invoices),
        vatRate: _vatRate,
        vatEnabled: _vatEnabled,
      ));
    } catch (e) {
      emit(SaleInvoiceError(e.toString()));
    }
  }

  void _onAddItem(AddItemToCart event, Emitter<SaleInvoiceState> emit) {
    final idx = _cart.indexWhere((i) => i.productId == event.item.productId && i.unitId == event.item.unitId);
    if (idx >= 0) {
      _cart[idx] = _cart[idx].copyWith(quantity: _cart[idx].quantity + 1);
    } else {
      _cart.add(event.item);
    }
    _emitCart(emit);
  }

  void _onRemoveItem(RemoveItemFromCart event, Emitter<SaleInvoiceState> emit) {
    _cart.removeAt(event.index);
    _emitCart(emit);
  }

  void _onUpdateItem(UpdateCartItem event, Emitter<SaleInvoiceState> emit) {
    _cart[event.index] = event.item;
    _emitCart(emit);
  }

  void _onClearCart(ClearCart event, Emitter<SaleInvoiceState> emit) {
    _cart = [];
    _emitCart(emit);
  }

  void _emitCart(Emitter<SaleInvoiceState> emit) {
    emit(SaleInvoiceCartState(
      items: List.from(_cart), 
      invoices: _invoices,
      vatRate: _vatRate,
      vatEnabled: _vatEnabled,
    ));
  }

  Future<void> _onSave(SaveSaleInvoice event, Emitter<SaleInvoiceState> emit) async {
    if (_cart.isEmpty) {
      emit(SaleInvoiceError('لا يوجد منتجات في الفاتورة'));
      return;
    }
    try {
      final invoiceNumber = 'INV-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
      final subtotal = _cart.fold(0.0, (s, i) => s + i.total);
      final total = subtotal - event.discount + event.tax;
      final remaining = total - event.paid;

      final invoiceCompanion = SaleInvoicesCompanion(
        invoiceNumber: Value(invoiceNumber),
        customerId: Value(event.customerId),
        subtotal: Value(subtotal),
        discount: Value(event.discount),
        tax: Value(event.tax),
        total: Value(total),
        paid: Value(event.paid),
        remaining: Value(remaining),
        // تعديل الحالة هنا: إذا كان المدفوع 0 تصبح "آجلة"
        status: Value(remaining <= 0 ? 'مدفوعة' : event.paid > 0 ? 'جزئية' : 'آجلة'),
        notes: Value(event.notes),
      );

      final items = _cart.map((i) => SaleInvoiceItemsCompanion(
        productId: Value(i.productId),
        unitId: Value(i.unitId),
        conversionFactor: Value(i.conversionFactor),
        quantity: Value(i.quantity),
        price: Value(i.price),
        discount: Value(i.discount),
        total: Value(i.total),
      )).toList();

      await repository.createSaleInvoice(invoice: invoiceCompanion, items: items);

      _cart = [];
      add(LoadSaleInvoices());
      emit(SaleInvoiceSaved(invoiceNumber));
    } catch (e) {
      emit(SaleInvoiceError(e.toString()));
    }
  }
}
