import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../core/database/app_database.dart';
import '../../../core/repositories/reports_repository.dart';
import '../../../core/repositories/products_repository.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/di/injection.dart';

// ── Events ──
abstract class ReportsEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadDashboardStats extends ReportsEvent {}

class LoadReportByDateRange extends ReportsEvent {
  final DateTime from;
  final DateTime to;
  LoadReportByDateRange(this.from, this.to);
  @override
  List<Object?> get props => [from, to];
}

// ── States ──
abstract class ReportsState extends Equatable {
  @override
  List<Object?> get props => [];
}

class ReportsInitial extends ReportsState {}
class ReportsLoading extends ReportsState {}

class DashboardStatsLoaded extends ReportsState {
  final double totalSales;
  final double totalPurchases;
  final double profit;
  final double customerBalance;
  final double supplierBalance;
  final double inventoryValue;
  final Map<DateTime, double> last7DaysSales;
  final List<Product> lowStockProducts;

  DashboardStatsLoaded({
    required this.totalSales,
    required this.totalPurchases,
    required this.profit,
    required this.customerBalance,
    required this.supplierBalance,
    required this.inventoryValue,
    required this.last7DaysSales,
    required this.lowStockProducts,
  });

  @override
  List<Object?> get props => [
    totalSales,
    totalPurchases,
    profit,
    customerBalance,
    supplierBalance,
    inventoryValue,
    last7DaysSales,
    lowStockProducts,
  ];
}

class ReportLoaded extends ReportsState {
  final double totalSales;
  final double totalPurchases;
  final double profit;
  final List<SaleInvoice> saleInvoices;
  final List<PurchaseInvoice> purchaseInvoices;
  final DateTime from;
  final DateTime to;

  ReportLoaded({
    required this.totalSales,
    required this.totalPurchases,
    required this.profit,
    required this.saleInvoices,
    required this.purchaseInvoices,
    required this.from,
    required this.to,
  });

  @override
  List<Object?> get props => [totalSales, totalPurchases, profit, from, to];
}

class ReportsError extends ReportsState {
  final String message;
  ReportsError(this.message);
  @override
  List<Object?> get props => [message];
}

// ── BLoC ──
class ReportsBloc extends Bloc<ReportsEvent, ReportsState> {
  final ReportsRepository repository;
  final ProductsRepository productsRepository;

  ReportsBloc(this.repository, {required this.productsRepository}) : super(ReportsInitial()) {
    on<LoadDashboardStats>(_onLoadDashboard);
    on<LoadReportByDateRange>(_onLoadReport);
  }

  Future<void> _onLoadDashboard(
      LoadDashboardStats event, Emitter<ReportsState> emit) async {
    emit(ReportsLoading());
    try {
      final authService = sl<AuthService>();
      final user = authService.currentUser;
      final viewAll = authService.hasPermission('view_all_reports');
      
      final now = DateTime.now();
      final firstOfMonth = DateTime(now.year, now.month, 1);

      final totalSales = await repository.getTotalSales(
        from: firstOfMonth, to: now, userId: user?.id, viewAll: viewAll);
      final totalPurchases = await repository.getTotalPurchases(
        from: firstOfMonth, to: now, userId: user?.id, viewAll: viewAll);
      final profit = await repository.getProfit(
        from: firstOfMonth, to: now, userId: user?.id, viewAll: viewAll);
      
      final customerBalance = await repository.getTotalCustomerBalance();
      final supplierBalance = await repository.getTotalSupplierBalance();
      final inventoryValue = await repository.getTotalInventoryValue();
      
      final last7Days = await repository.getLast7DaysSales(
        userId: user?.id, viewAll: viewAll);
      final lowStock = await productsRepository.getLowStockProducts();

      emit(DashboardStatsLoaded(
        totalSales: totalSales,
        totalPurchases: totalPurchases,
        profit: profit,
        customerBalance: customerBalance,
        supplierBalance: supplierBalance,
        inventoryValue: inventoryValue,
        last7DaysSales: last7Days,
        lowStockProducts: lowStock,
      ));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _onLoadReport(
      LoadReportByDateRange event, Emitter<ReportsState> emit) async {
    emit(ReportsLoading());
    try {
      final authService = sl<AuthService>();
      final user = authService.currentUser;
      final viewAll = authService.hasPermission('view_all_reports');

      final totalSales = await repository.getTotalSales(
        from: event.from, to: event.to, userId: user?.id, viewAll: viewAll);
      final totalPurchases = await repository.getTotalPurchases(
        from: event.from, to: event.to, userId: user?.id, viewAll: viewAll);
      final profit = await repository.getProfit(
        from: event.from, to: event.to, userId: user?.id, viewAll: viewAll);
      
      emit(ReportLoaded(
        totalSales: totalSales,
        totalPurchases: totalPurchases,
        profit: profit,
        saleInvoices: const [],
        purchaseInvoices: const [],
        from: event.from,
        to: event.to,
      ));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }
}
