import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/di/injection.dart';
import 'core/theme/app_theme.dart';
import 'features/customers/bloc/customers_bloc.dart';
import 'features/suppliers/bloc/suppliers_bloc.dart';
import 'features/inventory/bloc/inventory_bloc.dart';
import 'features/invoices/bloc/sale_invoice_bloc.dart';
import 'features/invoices/bloc/purchase_invoice_bloc.dart';
import 'features/reports/bloc/reports_bloc.dart';
import 'features/reports/bloc/journal_bloc.dart';
import 'features/dashboard/bloc/settings_bloc.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/splash_screen.dart';
import 'features/manufacturing/bloc/manufacturing_bloc.dart';

void main() async {
  // 1. ضمان تهيئة خدمات Flutter
  WidgetsFlutterBinding.ensureInitialized();
  
  // 2. تهيئة التنسيقات واللغات (سريعة)
  await initializeDateFormatting('ar', null);
  
  // 3. تهيئة حقن التبعيات (سريعة)
  await setupDependencies();

  // 4. تشغيل التطبيق فوراً دون انتظار قاعدة البيانات
  runApp(const AccountingApp());
}

class AccountingApp extends StatelessWidget {
  const AccountingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      builder: (_, __) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => sl<AuthBloc>()..add(CheckSavedAuthRequested())),
          BlocProvider(create: (_) => sl<CustomersBloc>()..add(LoadCustomers())),
          BlocProvider(create: (_) => sl<SuppliersBloc>()..add(LoadSuppliers())),
          BlocProvider(create: (_) => sl<InventoryBloc>()..add(LoadProducts())),
          BlocProvider(create: (_) => sl<SaleInvoiceBloc>()..add(LoadSaleInvoices())),
          BlocProvider(create: (_) => sl<PurchaseInvoiceBloc>()..add(LoadPurchaseInvoices())),
          BlocProvider(create: (_) => sl<ReportsBloc>()..add(LoadDashboardStats())),
          BlocProvider(create: (_) => sl<JournalBloc>()..add(LoadJournalEntries())),
          BlocProvider(create: (_) => sl<SettingsBloc>()..add(LoadSettings())),
          BlocProvider(create: (_) => sl<ManufacturingBloc>()),
        ],
        child: MaterialApp(
          title: 'نظام المحاسبة الشامل',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.theme,
          locale: const Locale('ar', 'SA'),
          home: const SplashScreen(),
        ),
      ),
    );
  }
}
