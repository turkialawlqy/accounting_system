import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../core/services/auth_service.dart';
import '../../core/di/injection.dart';
import '../reports/bloc/reports_bloc.dart';
import '../customers/customers_page.dart';
import '../suppliers/suppliers_page.dart';
import '../inventory/inventory_page.dart';
import '../invoices/sale_invoices_page.dart';
import '../invoices/purchase_invoices_page.dart';
import '../reports/reports_page.dart';
import '../vouchers/vouchers_page.dart';
import '../accounts/accounts_page.dart';
import '../reports/fiscal_years_page.dart';
import '../reports/ledger_page.dart';
import '../reports/journal_entries_page.dart';
import '../reports/vat_report_page.dart';
import '../auth/users_management_page.dart';
import '../auth/roles_management_page.dart';
import '../manufacturing/manufacturing_page.dart';
import '../payroll/payroll_page.dart';
import 'settings_page.dart';
import '../auth/bloc/auth_bloc.dart';
import '../auth/login_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selectedIndex = 0;

  void _onNavigate(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  late final List<Widget> _pages = [
    _DashboardLauncher(onNavigate: _onNavigate), // 0
    const SaleInvoicesPage(),                    // 1
    const PurchaseInvoicesPage(),                // 2
    const InventoryPage(),                       // 3
    const ReportsPage(),                         // 4
    const AccountsPage(),                        // 5
    const VouchersPage(),                        // 6
    const CustomersPage(),                       // 7
    const SuppliersPage(),                       // 8
    const LedgerPage(),                          // 9
    const FiscalYearsPage(),                     // 10
    const JournalEntriesPage(),                  // 11
    const SettingsPage(),                        // 12
    const VatReportPage(),                       // 13
    const UsersManagementPage(),                 // 14
    const RolesManagementPage(),                 // 15
    const ManufacturingPage(),                   // 16
    const PayrollPage(),                         // 17
  ];

  final List<String> _titles = const [
    'الرئيسية',
    'فواتير المبيعات',
    'فواتير المشتريات',
    'المخزون',
    'التقارير المالية',
    'دليل الحسابات',
    'سندات القبض والصرف',
    'العملاء',
    'الموردون',
    'كشف حساب',
    'السنوات المالية',
    'القيود اليومية',
    'إعدادات المؤسسة',
    'تقرير الإقرار الضريبي',
    'إدارة المستخدمين',
    'مجموعات الصلاحيات',
    'نظام التصنيع',
    'شؤون الموظفين والرواتب',
  ];

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final authService = sl<AuthService>();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: isDesktop ? null : AppBar(
          title: Text(_titles[_selectedIndex < _titles.length ? _selectedIndex : 0]),
        ),
        drawer: isDesktop ? null : _AppDrawer(
          onNavigate: _onNavigate,
          authService: authService,
        ),
        body: Row(
          children: [
            if (isDesktop) 
              _buildDesktopSidebar(authService),
            Expanded(
              child: Column(
                children: [
                  if (isDesktop) _buildDesktopHeader(authService),
                  Expanded(
                    child: IndexedStack(
                      index: _selectedIndex,
                      children: _pages,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: isDesktop ? null : NavigationBar(
          selectedIndex: _selectedIndex > 4 ? 0 : _selectedIndex,
          onDestinationSelected: (i) => setState(() => _selectedIndex = i),
          backgroundColor: Colors.white,
          indicatorColor: AppColors.primary.withOpacity(0.1),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'الرئيسية'),
            NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'مبيعات'),
            NavigationDestination(icon: Icon(Icons.shopping_cart_outlined), label: 'مشتريات'),
            NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'المخزون'),
            NavigationDestination(icon: Icon(Icons.bar_chart_outlined), label: 'التقارير'),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopSidebar(AuthService auth) {
    return Container(
      width: 250,
      color: AppColors.primary,
      child: ListView(
        children: [
          const DrawerHeader(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.account_balance, size: 50, color: Colors.white),
                SizedBox(height: 8),
                Text('نظام المحاسبة', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
              ],
            ),
          ),
          _sidebarItem(0, Icons.dashboard, 'الرئيسية'),
          _sidebarItem(1, Icons.receipt_long, 'فواتير المبيعات'),
          _sidebarItem(2, Icons.shopping_cart, 'فواتير المشتريات'),
          _sidebarItem(3, Icons.inventory_2, 'المخزون'),
          _sidebarItem(16, Icons.precision_manufacturing, 'نظام التصنيع'),
          _sidebarItem(17, Icons.badge, 'الرواتب والموظفين'),
          _sidebarItem(4, Icons.bar_chart, 'التقارير المالية'),
          
          if (auth.isAccountant()) ...[
            const Divider(color: Colors.white24),
            _sidebarItem(5, Icons.account_tree, 'دليل الحسابات'),
            _sidebarItem(11, Icons.history_edu, 'القيود اليومية'),
            _sidebarItem(6, Icons.receipt, 'سندات القبض والصرف'),
            _sidebarItem(9, Icons.list_alt, 'كشف حساب تفصيلي'),
            _sidebarItem(13, Icons.calculate, 'الإقرار الضريبي'),
          ],

          const Divider(color: Colors.white24),
          _sidebarItem(7, Icons.people, 'العملاء'),
          _sidebarItem(8, Icons.local_shipping, 'الموردون'),

          if (auth.isAdmin()) ...[
            const Divider(color: Colors.white24),
            _sidebarItem(14, Icons.manage_accounts, 'إدارة المستخدمين'),
            _sidebarItem(15, Icons.security, 'مجموعات الصلاحيات'),
            _sidebarItem(10, Icons.calendar_month, 'السنوات المالية'),
            _sidebarItem(12, Icons.settings, 'الإعدادات'),
          ],
        ],
      ),
    );
  }

  Widget _sidebarItem(int index, IconData icon, String label) {
    bool selected = _selectedIndex == index;
    return ListTile(
      leading: Icon(icon, color: selected ? Colors.amber : Colors.white70),
      title: Text(label, style: TextStyle(color: selected ? Colors.amber : Colors.white, fontFamily: 'Cairo', fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
      onTap: () => setState(() => _selectedIndex = index),
      selected: selected,
      tileColor: selected ? Colors.white.withOpacity(0.1) : null,
    );
  }

  Widget _buildDesktopHeader(AuthService auth) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      color: Colors.white,
      child: Row(
        children: [
          Text(_titles[_selectedIndex < _titles.length ? _selectedIndex : 0], style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(auth.currentUser?.username ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(_getRoleDisplay(auth.currentUser?.role), style: const TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
          const SizedBox(width: 16),
          IconButton(
            icon: const Icon(Icons.logout, color: AppColors.danger),
            onPressed: () {
              context.read<AuthBloc>().add(LogoutRequested());
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
            },
          ),
        ],
      ),
    );
  }

  String _getRoleDisplay(String? role) {
    switch (role) {
      case 'admin': return 'مدير النظام';
      case 'accountant': return 'محاسب';
      case 'vendor': return 'بائع';
      default: return '';
    }
  }
}

class _DashboardLauncher extends StatelessWidget {
  final Function(int) onNavigate;
  const _DashboardLauncher({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final auth = sl<AuthService>();

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.all(isDesktop ? 40 : 20),
        children: [
          Text(
            'أهلاً بك، ماذا تريد أن تفعل اليوم؟',
            style: TextStyle(
              fontSize: isDesktop ? 28 : 20,
              fontWeight: FontWeight.bold,
              fontFamily: 'Cairo',
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 30),
          GridView.count(
            crossAxisCount: isDesktop ? 4 : 2,
            shrinkWrap: true,
            mainAxisSpacing: 20,
            crossAxisSpacing: 20,
            childAspectRatio: 1.2,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _TaskCard(title: 'فاتورة مبيعات', icon: Icons.add_shopping_cart, color: AppColors.saleColor, onTap: () => onNavigate(1)),
              _TaskCard(title: 'فاتورة مشتريات', icon: Icons.shopping_bag, color: AppColors.purchaseColor, onTap: () => onNavigate(2)),
              _TaskCard(title: 'نظام التصنيع', icon: Icons.precision_manufacturing, color: Colors.purple, onTap: () => onNavigate(16)),
              _TaskCard(title: 'الرواتب والموظفين', icon: Icons.badge, color: Colors.teal, onTap: () => onNavigate(17)),
              _TaskCard(title: 'المخزون', icon: Icons.inventory_2, color: AppColors.accent, onTap: () => onNavigate(3)),
              _TaskCard(title: 'العملاء', icon: Icons.person_add, color: Colors.blue, onTap: () => onNavigate(7)),
              
              if (auth.isAccountant()) ...[
                _TaskCard(title: 'سند قبض', icon: Icons.file_download_outlined, color: AppColors.profitColor, onTap: () => onNavigate(6)),
                _TaskCard(title: 'سند صرف', icon: Icons.file_upload_outlined, color: AppColors.danger, onTap: () => onNavigate(6)),
                _TaskCard(title: 'كشف حساب', icon: Icons.list_alt, color: Colors.purple, onTap: () => onNavigate(9)),
              ],

              if (auth.isAdmin()) ...[
                _TaskCard(title: 'إدارة المستخدمين', icon: Icons.manage_accounts, color: Colors.indigo, onTap: () => onNavigate(14)),
                _TaskCard(title: 'مجموعات الصلاحيات', icon: Icons.security, color: Colors.brown, onTap: () => onNavigate(15)),
                _TaskCard(title: 'إعدادات الشركة', icon: Icons.business, color: Colors.orange, onTap: () => onNavigate(12)),
              ]
            ],
          ),
        ],
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _TaskCard({required this.title, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Card(
        elevation: 4,
        shadowColor: color.withOpacity(0.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 35),
            ),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Cairo', fontSize: 14)),
          ],
        ),
      ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  final Function(int) onNavigate;
  final AuthService authService;
  const _AppDrawer({required this.onNavigate, required this.authService});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: AppColors.primary),
            child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.account_circle, size: 50, color: Colors.white),
              const SizedBox(height: 8),
              Text(authService.currentUser?.username ?? 'مستخدم', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Cairo'))
            ])),
          ),
          _drawerItem(context, 0, Icons.dashboard, 'الرئيسية'),
          _drawerItem(context, 1, Icons.receipt_long, 'المبيعات'),
          _drawerItem(context, 2, Icons.shopping_cart, 'المشتريات'),
          _drawerItem(context, 3, Icons.inventory_2, 'المخزون'),
          _drawerItem(context, 16, Icons.precision_manufacturing, 'نظام التصنيع'),
          _drawerItem(context, 17, Icons.badge, 'الرواتب والموظفين'),
          _drawerItem(context, 4, Icons.bar_chart, 'التقارير المالية'),
          
          if (authService.isAccountant()) ...[
            const Divider(),
            _drawerItem(context, 5, Icons.account_tree, 'دليل الحسابات'),
            _drawerItem(context, 11, Icons.history_edu, 'القيود اليومية'),
            _drawerItem(context, 6, Icons.receipt, 'سندات القبض والصرف'),
            _drawerItem(context, 9, Icons.list_alt, 'كشف حساب تفصيلي'),
            _drawerItem(context, 13, Icons.calculate, 'الإقرار الضريبي'),
          ],

          const Divider(),
          _drawerItem(context, 7, Icons.people, 'العملاء'),
          _drawerItem(context, 8, Icons.local_shipping, 'الموردون'),

          if (authService.isAdmin()) ...[
            const Divider(),
            _drawerItem(context, 14, Icons.manage_accounts, 'إدارة المستخدمين'),
            _drawerItem(context, 15, Icons.security, 'مجموعات الصلاحيات'),
            _drawerItem(context, 10, Icons.calendar_month, 'السنوات المالية'),
            _drawerItem(context, 12, Icons.settings, 'إعدادات المؤسسة'),
          ],
          
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.danger),
            title: const Text('تسجيل الخروج'),
            onTap: () {
              context.read<AuthBloc>().add(LogoutRequested());
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
            },
          ),
        ],
      ),
    );
  }

  Widget _drawerItem(BuildContext context, int index, IconData icon, String label) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(label, style: const TextStyle(fontFamily: 'Cairo')),
      onTap: () {
        Navigator.pop(context);
        onNavigate(index);
      },
    );
  }
}
