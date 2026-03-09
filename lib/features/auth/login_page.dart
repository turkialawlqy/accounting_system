import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'bloc/auth_bloc.dart';
import '../dashboard/dashboard_page.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/injection.dart';
import '../../core/services/auth_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _rememberMe = false;

  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(CheckSavedAuthRequested());
  }

  void _showPinDialog(BuildContext parentContext) {
    final pinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('أدخل الرمز السريع (PIN)', textAlign: TextAlign.center),
        content: TextField(
          controller: pinCtrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, letterSpacing: 20),
          decoration: const InputDecoration(counterText: ''),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final success = await sl<AuthService>().loginWithPin(pinCtrl.text);
              if (success && mounted) {
                Navigator.pop(ctx);
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const DashboardPage()));
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرمز السريع غير صحيح')));
              }
            },
            child: const Text('دخول'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Card(
              elevation: 8,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Form(
                  key: _formKey,
                  child: BlocConsumer<AuthBloc, AuthState>(
                    listener: (context, state) {
                      if (state is Authenticated) {
                        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const DashboardPage()));
                      }
                      if (state is Unauthenticated) {
                        if (state.savedUsername != null) {
                          _usernameCtrl.text = state.savedUsername!;
                          setState(() => _rememberMe = true);
                        }
                      }
                      if (state is AuthError) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message), backgroundColor: AppColors.danger));
                      }
                    },
                    builder: (context, state) {
                      bool canBiometric = (state is Unauthenticated) ? state.canUseBiometrics : false;

                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.account_balance, size: 80, color: AppColors.primary),
                          const SizedBox(height: 16),
                          const Text('نظام المحاسبة الشامل', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'Cairo', color: AppColors.primary)),
                          const SizedBox(height: 32),
                          TextFormField(
                            controller: _usernameCtrl,
                            decoration: const InputDecoration(labelText: 'اسم المستخدم', prefixIcon: Icon(Icons.person_outline)),
                            validator: (v) => v!.isEmpty ? 'يرجى إدخال اسم المستخدم' : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _passwordCtrl,
                            decoration: const InputDecoration(labelText: 'كلمة المرور', prefixIcon: Icon(Icons.lock_outline)),
                            obscureText: true,
                            validator: (v) => v!.isEmpty ? 'يرجى إدخال كلمة المرور' : null,
                          ),
                          Row(
                            children: [
                              Checkbox(value: _rememberMe, onChanged: (v) => setState(() => _rememberMe = v ?? false), activeColor: AppColors.primary),
                              const Text('تذكرني', style: TextStyle(fontFamily: 'Cairo')),
                            ],
                          ),
                          const SizedBox(height: 24),
                          if (state is AuthLoading)
                            const CircularProgressIndicator()
                          else ...[
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: () {
                                  if (_formKey.currentState!.validate()) {
                                    context.read<AuthBloc>().add(LoginRequested(_usernameCtrl.text, _passwordCtrl.text, rememberMe: _rememberMe));
                                  }
                                },
                                child: const Text('دخول'),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                if (canBiometric)
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => context.read<AuthBloc>().add(BiometricLoginRequested()),
                                      icon: const Icon(Icons.fingerprint),
                                      label: const Text('بصمة'),
                                    ),
                                  ),
                                if (canBiometric) const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _showPinDialog(context),
                                    icon: const Icon(Icons.apps),
                                    label: const Text('رمز PIN'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
