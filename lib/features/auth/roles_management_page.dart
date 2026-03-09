import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/di/injection.dart';
import 'bloc/roles_bloc.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';

class RolesManagementPage extends StatelessWidget {
  const RolesManagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<RolesBloc>()..add(LoadRoles()),
      child: const _RolesManagementView(),
    );
  }
}

class _RolesManagementView extends StatelessWidget {
  const _RolesManagementView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة مجموعات الصلاحيات'),
      ),
      body: BlocBuilder<RolesBloc, RolesState>(
        builder: (context, state) {
          if (state is RolesLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is RolesLoaded) {
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: state.roles.length,
              itemBuilder: (context, index) {
                final role = state.roles[index];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.group_work, color: AppColors.primary),
                    title: Text(role.name),
                    subtitle: Text(role.description ?? ''),
                    trailing: const Icon(Icons.settings),
                    onTap: () => _showPermissionsDialog(context, role, state.rolePermissions[role.id] ?? []),
                  ),
                );
              },
            );
          }
          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddRoleDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddRoleDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => BlocProvider.value(
        value: context.read<RolesBloc>(),
        child: AlertDialog(
          title: const Text('إضافة مجموعة جديدة'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'اسم المجموعة'),
                  validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                ),
                TextFormField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'الوصف'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  context.read<RolesBloc>().add(AddRole(
                    name: nameCtrl.text,
                    description: descCtrl.text,
                  ));
                  Navigator.pop(ctx);
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPermissionsDialog(BuildContext context, Role role, List<RolePermission> currentPerms) {
    final Map<String, bool> permissions = {
      'view_all_sales': false,
      'view_all_reports': false,
      'manage_users': false,
      'manage_settings': false,
      'manage_accounts': false,
    };

    for (var p in currentPerms) {
      if (permissions.containsKey(p.permissionKey)) {
        permissions[p.permissionKey] = p.isAllowed;
      }
    }

    final List<Map<String, String>> permissionLabels = [
      {'key': 'view_all_sales', 'label': 'رؤية كافة الفواتير'},
      {'key': 'view_all_reports', 'label': 'رؤية كافة التقارير'},
      {'key': 'manage_users', 'label': 'إدارة المستخدمين'},
      {'key': 'manage_settings', 'label': 'إدارة الإعدادات'},
      {'key': 'manage_accounts', 'label': 'إدارة دليل الحسابات'},
    ];

    showDialog(
      context: context,
      builder: (ctx) => BlocProvider.value(
        value: context.read<RolesBloc>(),
        child: StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: Text('صلاحيات مجموعة: ${role.name}'),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView(
                shrinkWrap: true,
                children: permissionLabels.map((p) {
                  return CheckboxListTile(
                    title: Text(p['label']!),
                    value: permissions[p['key']],
                    onChanged: role.isSystem && p['key'] == 'manage_users' && role.name == 'مدير النظام' 
                      ? null // حماية للمدير الأساسي
                      : (v) => setState(() => permissions[p['key']!] = v ?? false),
                  );
                }).toList(),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
              ElevatedButton(
                onPressed: () {
                  context.read<RolesBloc>().add(UpdatePermissions(
                    roleId: role.id,
                    permissions: permissions,
                  ));
                  Navigator.pop(ctx);
                },
                child: const Text('حفظ الصلاحيات'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
