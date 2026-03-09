import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/di/injection.dart';
import 'bloc/users_bloc.dart';
import 'bloc/roles_bloc.dart'; // أضفت هذا
import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';

class UsersManagementPage extends StatelessWidget {
  const UsersManagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => sl<UsersBloc>()..add(LoadUsers())),
        BlocProvider(create: (context) => sl<RolesBloc>()..add(LoadRoles())),
      ],
      child: const _UsersManagementView(),
    );
  }
}

class _UsersManagementView extends StatelessWidget {
  const _UsersManagementView();

  void _showAddUserDialog(BuildContext context) {
    final usernameCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    int? selectedRoleId;
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<UsersBloc>()),
          BlocProvider.value(value: context.read<RolesBloc>()),
        ],
        child: StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('إضافة مستخدم جديد'),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: usernameCtrl,
                    decoration: const InputDecoration(labelText: 'اسم المستخدم'),
                    validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: passwordCtrl,
                    decoration: const InputDecoration(labelText: 'كلمة المرور'),
                    obscureText: true,
                    validator: (v) => v!.isEmpty ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 16),
                  
                  // جلب المجموعات ديناميكياً من قاعدة البيانات
                  BlocBuilder<RolesBloc, RolesState>(
                    builder: (context, state) {
                      if (state is RolesLoaded) {
                        return DropdownButtonFormField<int>(
                          value: selectedRoleId,
                          decoration: const InputDecoration(labelText: 'اختر مجموعة الصلاحيات'),
                          items: state.roles.map((r) => DropdownMenuItem(
                            value: r.id,
                            child: Text(r.name),
                          )).toList(),
                          onChanged: (v) => setState(() => selectedRoleId = v),
                          validator: (v) => v == null ? 'يرجى اختيار مجموعة' : null,
                        );
                      }
                      return const LinearProgressIndicator();
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
              ElevatedButton(
                onPressed: () {
                  if (formKey.currentState!.validate()) {
                    // إرسال طلب إضافة المستخدم مع رقم المجموعة الفعلي
                    context.read<UsersBloc>().add(AddUser(
                      username: usernameCtrl.text,
                      password: passwordCtrl.text,
                      role: 'custom', // للحفاظ على الحقل القديم
                      roleId: selectedRoleId, // استخدام رقم المجموعة الجديد
                    ));
                    Navigator.pop(ctx);
                  }
                },
                child: const Text('حفظ'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة المستخدمين'),
      ),
      body: BlocBuilder<UsersBloc, UsersState>(
        builder: (context, state) {
          if (state is UsersLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is UsersLoaded) {
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: state.users.length,
              itemBuilder: (context, index) {
                final user = state.users[index];
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person)),
                    title: Text(user.username),
                    subtitle: Text('رقم المجموعة: ${user.roleId ?? "غير محدد"}'),
                    trailing: user.username == 'admin' 
                        ? const Icon(Icons.lock, color: Colors.grey)
                        : const Icon(Icons.chevron_right),
                  ),
                );
              },
            );
          }
          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddUserDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}
