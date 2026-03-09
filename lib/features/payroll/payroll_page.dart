import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../core/di/injection.dart';
import '../../core/theme/app_theme.dart';
import '../../core/database/app_database.dart';
import 'bloc/payroll_bloc.dart';

class PayrollPage extends StatefulWidget {
  const PayrollPage({super.key});

  @override
  State<PayrollPage> createState() => _PayrollPageState();
}

class _PayrollPageState extends State<PayrollPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<PayrollBloc>()..add(LoadEmployees())..add(LoadSalarySlips()),
      child: Scaffold(
        appBar: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'الموظفين', icon: Icon(Icons.people)),
            Tab(text: 'مسيرات الرواتب', icon: Icon(Icons.payments)),
          ],
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            const _EmployeesList(),
            const _SalarySlipsList(),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _showAddDialog(context),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    if (_tabController.index == 0) {
      _showAddEmployeeDialog(context);
    } else {
      // Logic for adding salary slip
    }
  }

  void _showAddEmployeeDialog(BuildContext context) {
    final nameController = TextEditingController();
    final numberController = TextEditingController();
    final salaryController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة موظف جديد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'اسم الموظف')),
            TextField(controller: numberController, decoration: const InputDecoration(labelText: 'الرقم الوظيفي')),
            TextField(controller: salaryController, decoration: const InputDecoration(labelText: 'الراتب الأساسي'), keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              context.read<PayrollBloc>().add(AddEmployee(
                name: nameController.text,
                employeeNumber: numberController.text,
                basicSalary: double.tryParse(salaryController.text) ?? 0,
              ));
              Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}

class _EmployeesList extends StatelessWidget {
  const _EmployeesList();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PayrollBloc, PayrollState>(
      builder: (context, state) {
        if (state is PayrollLoading) return const Center(child: CircularProgressIndicator());
        if (state is PayrollLoaded) {
          return ListView.builder(
            itemCount: state.employees.length,
            itemBuilder: (context, index) {
              final emp = state.employees[index];
              return ListTile(
                title: Text(emp.name),
                subtitle: Text('رقم: ${emp.employeeNumber} | راتب: ${emp.basicSalary}'),
                trailing: const Icon(Icons.chevron_right),
              );
            },
          );
        }
        return const Center(child: Text('لا يوجد موظفين'));
      },
    );
  }
}

class _SalarySlipsList extends StatelessWidget {
  const _SalarySlipsList();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PayrollBloc, PayrollState>(
      builder: (context, state) {
        if (state is PayrollLoaded) {
          return ListView.builder(
            itemCount: state.salarySlips.length,
            itemBuilder: (context, index) {
              final slip = state.salarySlips[index];
              return ListTile(
                title: Text('مسير شهر ${slip.month} - ${slip.year}'),
                subtitle: Text('الصافي: ${slip.netSalary} | الحالة: ${slip.status}'),
              );
            },
          );
        }
        return const Center(child: Text('لا يوجد مسيرات رواتب'));
      },
    );
  }
}
