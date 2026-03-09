import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/repositories/invoices_repository.dart';
import '../../../core/di/injection.dart';

class PurchaseInvoiceItemDraft extends Equatable {
  final int productId;
  final String productName;
  final int? unitId;
  final String unitName;
  final double conversionFactor;
  final double quantity;
  final double price;
  final double discount;

  const PurchaseInvoiceItemDraft({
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

  PurchaseInvoiceItemDraft copyWith({
    int? unitId,
    String? unitName,
    double? conversionFactor,
    double? quantity,
    double? price,
    double? discount,
  }) =>
      PurchaseInvoiceItemDraft(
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

abstract class PurchaseInvoiceEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadPurchaseInvoices extends PurchaseInvoiceEvent {}

class AddPurchaseItemToCart extends PurchaseInvoiceEvent {
  final PurchaseInvoiceItemDraft item;
  AddPurchaseItemToCart(this.item);
  @override
  List<Object?> get props => [item];
}

class RemovePurchaseItemFromCart extends PurchaseInvoiceEvent {
  final int index;
  RemovePurchaseItemFromCart(this.index);
  @override
  List<Object?> get props => [index];
}

class UpdatePurchaseItemInCart extends PurchaseInvoiceEvent {
  final int index;
  final PurchaseInvoiceItemDraft item;
  UpdatePurchaseItemInCart(this.index, this.item);
  @override
  List<Object?> get props => [index, item];
}

class ClearPurchaseCart extends PurchaseInvoiceEvent {}

class SavePurchaseInvoice extends PurchaseInvoiceEvent {
  final int? supplierId;
  final double discount;
  final double tax;
  final double paid;
  final String? notes;
  SavePurchaseInvoice({this.supplierId, this.discount = 0, this.tax = 0, required this.paid, this.notes});
  @override
  List<Object?> get props => [supplierId, discount, tax, paid, notes];
}

abstract class PurchaseInvoiceState extends Equatable {
  @override
  List<Object?> get props => [];
}

class PurchaseInvoiceInitial extends PurchaseInvoiceState {}
class PurchaseInvoiceLoading extends PurchaseInvoiceState {}

class PurchaseInvoiceCartState extends PurchaseInvoiceState {
  final List<PurchaseInvoiceItemDraft> items;
  final List<PurchaseInvoice> invoices;
  final double vatRate;
  final bool vatEnabled;

  PurchaseInvoiceCartState({required this.items, required this.invoices, this.vatRate = 0, this.vatEnabled = false});

  double get subtotal => items.fold(0.0, (sum, item) => sum + item.total);
  double get calculatedTax => vatEnabled ? (subtotal * (vatRate / 100)) : 0.0;

  @override
  List<Object?> get props => [items, invoices, vatRate, vatEnabled, DateTime.now().millisecondsSinceEpoch];
}

class PurchaseInvoiceSaved extends PurchaseInvoiceState {
  final String invoiceNumber;
  PurchaseInvoiceSaved(this.invoiceNumber);
  @override
  List<Object?> get props => [invoiceNumber];
}

class PurchaseInvoiceError extends PurchaseInvoiceState {
  final String message;
  PurchaseInvoiceError(this.message);
  @override
  List<Object?> get props => [message];
}

class PurchaseInvoiceBloc extends Bloc<PurchaseInvoiceEvent, PurchaseInvoiceState> {
  final InvoicesRepository repository;
  List<PurchaseInvoiceItemDraft> _cart = [];
  List<PurchaseInvoice> _invoices = [];
  double _vatRate = 15.0;
  bool _vatEnabled = true;

  PurchaseInvoiceBloc(this.repository) : super(PurchaseInvoiceInitial()) {
    on<LoadPurchaseInvoices>(_onLoad);
    on<AddPurchaseItemToCart>(_onAddItem);
    on<RemovePurchaseItemFromCart>(_onRemoveItem);
    on<UpdatePurchaseItemInCart>(_onUpdateItem);
    on<ClearPurchaseCart>(_onClearCart);
    on<SavePurchaseInvoice>(_onSave);
  }

  Future<void> _onLoad(LoadPurchaseInvoices event, Emitter<PurchaseInvoiceState> emit) async {
    emit(PurchaseInvoiceLoading());
    try {
      final settings = await sl<AppDatabase>().settingsDao.getSettings();
      _vatRate = settings?.vatRate ?? 15.0;
      _vatEnabled = settings?.vatEnabled ?? true;
      _invoices = await repository.getAllPurchaseInvoices();
      _emitCart(emit);
    } catch (e) {
      emit(PurchaseInvoiceError(e.toString()));
    }
  }

  void _onAddItem(AddPurchaseItemToCart event, Emitter<PurchaseInvoiceState> emit) {
    _cart.add(event.item);
    _emitCart(emit);
  }

  void _onRemoveItem(RemovePurchaseItemFromCart event, Emitter<PurchaseInvoiceState> emit) {
    _cart.removeAt(event.index);
    _emitCart(emit);
  }

  void _onUpdateItem(UpdatePurchaseItemInCart event, Emitter<PurchaseInvoiceState> emit) {
    _cart[event.index] = event.item;
    _emitCart(emit);
  }

  void _onClearCart(ClearPurchaseCart event, Emitter<PurchaseInvoiceState> emit) {
    _cart = [];
    _emitCart(emit);
  }

  void _emitCart(Emitter<PurchaseInvoiceState> emit) {
    emit(PurchaseInvoiceCartState(items: List.from(_cart), invoices: List.from(_invoices), vatRate: _vatRate, vatEnabled: _vatEnabled));
  }

  Future<void> _onSave(SavePurchaseInvoice event, Emitter<PurchaseInvoiceState> emit) async {
    if (_cart.isEmpty) {
      emit(PurchaseInvoiceError('لا يوجد منتجات في الفاتورة'));
      return;
    }
    try {
      final invoiceNumber = 'PUR-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
      final subtotal = _cart.fold(0.0, (s, i) => s + i.total);
      final total = subtotal - event.discount + event.tax;
      final remaining = total - event.paid;

      final invoiceCompanion = PurchaseInvoicesCompanion(
        invoiceNumber: Value(invoiceNumber),
        supplierId: Value(event.supplierId),
        subtotal: Value(subtotal),
        discount: Value(event.discount),
        tax: Value(event.tax),
        total: Value(total),
        paid: Value(event.paid),
        remaining: Value(remaining),
        status: Value(remaining <= 0 ? 'مدفوعة' : event.paid > 0 ? 'جزئية' : 'آجلة'),
        notes: Value(event.notes),
      );

      final items = _cart.map((i) => PurchaseInvoiceItemsCompanion(
        productId: Value(i.productId),
        unitId: Value(i.unitId),
        conversionFactor: Value(i.conversionFactor),
        quantity: Value(i.quantity),
        remainingQuantity: Value(i.quantity * i.conversionFactor),
        price: Value(i.price),
        discount: Value(i.discount),
        total: Value(i.total),
      )).toList();

      await repository.createPurchaseInvoice(invoice: invoiceCompanion, items: items);
      _cart = [];
      add(LoadPurchaseInvoices());
      emit(PurchaseInvoiceSaved(invoiceNumber));
    } catch (e) {
      emit(PurchaseInvoiceError(e.toString()));
    }
  }
}
