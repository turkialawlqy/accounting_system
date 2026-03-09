$base = "C:\Users\a7med\StudioProjects\accounting_system\lib"

# Create missing directories
New-Item -ItemType Directory -Force "$base\features\customers" | Out-Null

Write-Host "Fixing files..." -ForegroundColor Cyan

# Write customers_page.dart
$customersPage = @"
// lib/features/customers/customers_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/injection.dart';
import 'bloc/customers_bloc.dart';

class CustomersPage extends StatelessWidget {
  const CustomersPage({super.key});
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<CustomersBloc>()..add(LoadCustomers()),
      child: const _CustomersView(),
    );
  }
}

class _CustomersView extends StatefulWidget {
  const _CustomersView();
  @override
  State<_CustomersView> createState() => _CustomersViewState();
}

class _CustomersViewState extends State<_CustomersView> {
  final _searchCtrl = TextEditingController();
  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  void _showAddDialog(BuildContext ctx) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    showDialog(
      context: ctx,
      builder: (dialogCtx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('اضافة عميل'),
          content: Form(
            key: formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'الاسم'),
                validator: (v) => v!.isEmpty ? 'مطلوب' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'الجوال'),
                keyboardType: TextInputType.phone,
              ),
            ]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('الغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  ctx.read<CustomersBloc>().add(AddCustomer(
                    name: nameCtrl.text,
                    phone: phoneCtrl.text.isEmpty ? null : phoneCtrl.text,
                  ));
                  Navigator.pop(dialogCtx);
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('العملاء'),
          actions: [
            IconButton(
              icon: const Icon(Icons.person_add),
              onPressed: () => _showAddDialog(context),
            ),
          ],
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                hintText: 'بحث...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (q) => context.read<CustomersBloc>().add(SearchCustomers(q)),
            ),
          ),
          Expanded(
            child: BlocBuilder<CustomersBloc, CustomersState>(
              builder: (context, state) {
                if (state is CustomersLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is CustomersLoaded) {
                  if (state.filtered.isEmpty) {
                    return const Center(child: Text('لا يوجد عملاء'));
                  }
                  final fmt = NumberFormat('#,##0.00', 'ar');
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: state.filtered.length,
                    itemBuilder: (_, i) {
                      final c = state.filtered[i];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.primary.withOpacity(0.1),
                            child: Text(
                              c.name[0],
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(c.name),
                          subtitle: Text(c.phone ?? '---'),
                          trailing: Text(
                            '\${fmt.format(c.balance)} ر.س',
                            style: TextStyle(
                              color: c.balance > 0 ? AppColors.danger : AppColors.saleColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          onLongPress: () => showDialog(
                            context: context,
                            builder: (dialogCtx) => Directionality(
                              textDirection: TextDirection.rtl,
                              child: AlertDialog(
                                title: Text('حذف \${c.name}؟'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(dialogCtx),
                                    child: const Text('الغاء'),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.danger,
                                    ),
                                    onPressed: () {
                                      context.read<CustomersBloc>().add(DeleteCustomer(c.id));
                                      Navigator.pop(dialogCtx);
                                    },
                                    child: const Text('حذف'),
                                  ),
                                ],
                              ),
                            ),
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
        ]),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _showAddDialog(context),
          backgroundColor: AppColors.primary,
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }
}
"@
Set-Content "$base\features\customers\customers_page.dart" -Encoding UTF8 -Value $customersPage
Write-Host "OK customers_page.dart" -ForegroundColor Green

# Write purchase_invoices_page.dart
$purchasePage = @"
// lib/features/invoices/purchase_invoices_page.dart
export 'sale_invoices_page.dart' show PurchaseInvoicesPage;
"@
Set-Content "$base\features\invoices\purchase_invoices_page.dart" -Encoding UTF8 -Value $purchasePage
Write-Host "OK purchase_invoices_page.dart" -ForegroundColor Green

# Fix app_database.dart - replace the problematic fold lines
$dbContent = Get-Content "$base\core\database\app_database.dart" -Raw

$dbContent = $dbContent -replace 'return all\.fold\(0\.0, \(sum, c\) => sum \+ c\.balance\);', 'double t = 0; for (final c in all) { t += c.balance; } return t;'
$dbContent = $dbContent -replace 'return all\.fold\(0\.0, \(sum, s\) => sum \+ s\.balance\);', 'double t = 0; for (final s in all) { t += s.balance; } return t;'
$dbContent = $dbContent -replace 'return all\.fold\(0\.0, \(sum, p\) => sum \+ \(p\.stock \* p\.purchasePrice\)\);', 'double t = 0; for (final p in all) { t += p.stock * p.purchasePrice; } return t;'
$dbContent = $dbContent -replace 'return invoices\.fold\(0\.0, \(sum, i\) => sum \+ i\.total\);', 'double t = 0; for (final i in invoices) { t += i.total; } return t;'

Set-Content "$base\core\database\app_database.dart" -Encoding UTF8 -Value $dbContent
Write-Host "OK app_database.dart" -ForegroundColor Green

Write-Host ""
Write-Host "All done! Now run: flutter run -d windows" -ForegroundColor Green