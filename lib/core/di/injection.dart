import 'package:get_it/get_it.dart';
import '../database/app_database.dart';
import '../repositories/customers_repository.dart';
import '../repositories/suppliers_repository.dart';
import '../repositories/products_repository.dart';
import '../repositories/invoices_repository.dart';
import '../repositories/reports_repository.dart';
import '../repositories/accounts_repository.dart';
import '../repositories/vouchers_repository.dart';
import '../repositories/journal_repository.dart';
import '../repositories/users_repository.dart';
import '../repositories/roles_repository.dart';
import '../repositories/manufacturing_repository.dart';
import '../repositories/payroll_repository.dart';
import '../services/settings_service.dart';
import '../services/auth_service.dart';
import '../../features/customers/bloc/customers_bloc.dart';
import '../../features/suppliers/bloc/suppliers_bloc.dart';
import '../../features/inventory/bloc/inventory_bloc.dart';
import '../../features/invoices/bloc/sale_invoice_bloc.dart';
import '../../features/invoices/bloc/purchase_invoice_bloc.dart';
import '../../features/reports/bloc/reports_bloc.dart';
import '../../features/vouchers/bloc/vouchers_bloc.dart';
import '../../features/accounts/bloc/accounts_bloc.dart';
import '../../features/reports/bloc/journal_bloc.dart';
import '../../features/dashboard/bloc/settings_bloc.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/auth/bloc/users_bloc.dart';
import '../../features/auth/bloc/roles_bloc.dart';
import '../../features/manufacturing/bloc/manufacturing_bloc.dart';
import '../../features/payroll/bloc/payroll_bloc.dart';

final sl = GetIt.instance;

Future<void> setupDependencies() async {
  // Database
  sl.registerLazySingleton<AppDatabase>(() => AppDatabase());

  // Services
  sl.registerLazySingleton<SettingsService>(() => SettingsService());
  sl.registerLazySingleton<AuthService>(() => AuthService());

  // Repositories
  sl.registerLazySingleton<CustomersRepository>(() => CustomersRepository(sl<AppDatabase>().customersDao));
  sl.registerLazySingleton<SuppliersRepository>(() => SuppliersRepository(sl<AppDatabase>().suppliersDao));
  sl.registerLazySingleton<ProductsRepository>(() => ProductsRepository(sl<AppDatabase>().productsDao));
  sl.registerLazySingleton<InvoicesRepository>(() => InvoicesRepository(sl<AppDatabase>().invoicesDao));
  sl.registerLazySingleton<ReportsRepository>(() => ReportsRepository(sl<AppDatabase>().reportsDao));
  sl.registerLazySingleton<AccountsRepository>(() => AccountsRepository(sl<AppDatabase>().accountsDao));
  sl.registerLazySingleton<VouchersRepository>(() => VouchersRepository(sl<AppDatabase>().vouchersDao));
  sl.registerLazySingleton<JournalRepository>(() => JournalRepository(sl<AppDatabase>().journalEntriesDao));
  sl.registerLazySingleton<UsersRepository>(() => UsersRepository(sl<AppDatabase>().usersDao));
  sl.registerLazySingleton<RolesRepository>(() => RolesRepository(sl<AppDatabase>().rolesDao));
  sl.registerLazySingleton<ManufacturingRepository>(() => ManufacturingRepository(sl<AppDatabase>().manufacturingDao));
  sl.registerLazySingleton<PayrollRepository>(() => PayrollRepository(sl<AppDatabase>()));

  // BLoCs
  sl.registerFactory<CustomersBloc>(() => CustomersBloc(sl<CustomersRepository>()));
  sl.registerFactory<SuppliersBloc>(() => SuppliersBloc(sl<SuppliersRepository>()));
  sl.registerFactory<InventoryBloc>(() => InventoryBloc(sl<ProductsRepository>()));
  sl.registerFactory<SaleInvoiceBloc>(() => SaleInvoiceBloc(sl<InvoicesRepository>()));
  sl.registerFactory<PurchaseInvoiceBloc>(() => PurchaseInvoiceBloc(sl<InvoicesRepository>()));
  sl.registerFactory<ReportsBloc>(() => ReportsBloc(
    sl<ReportsRepository>(),
    productsRepository: sl<ProductsRepository>(),
  ));
  sl.registerFactory<VouchersBloc>(() => VouchersBloc(sl<VouchersRepository>()));
  sl.registerFactory<AccountsBloc>(() => AccountsBloc(sl<AccountsRepository>()));
  sl.registerFactory<JournalBloc>(() => JournalBloc(sl<JournalRepository>()));
  sl.registerFactory<SettingsBloc>(() => SettingsBloc(sl<SettingsService>()));
  sl.registerFactory<AuthBloc>(() => AuthBloc(sl<AuthService>()));
  sl.registerFactory<UsersBloc>(() => UsersBloc(sl<UsersRepository>()));
  sl.registerFactory<RolesBloc>(() => RolesBloc(sl<RolesRepository>()));
  sl.registerFactory<ManufacturingBloc>(() => ManufacturingBloc(sl<ManufacturingRepository>()));
  sl.registerFactory<PayrollBloc>(() => PayrollBloc(sl<PayrollRepository>()));
}
