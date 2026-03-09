import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/di/injection.dart';
import '../../core/services/backup_service.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_theme.dart';
import 'bloc/settings_bloc.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _addressCtrl;
  late TextEditingController _taxCtrl;
  late TextEditingController _currencyCtrl;
  late TextEditingController _vatRateCtrl;
  late TextEditingController _pinCtrl;
  String? _logoPath;
  bool _vatEnabled = true;
  bool _biometricsEnabled = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
    _emailCtrl = TextEditingController();
    _addressCtrl = TextEditingController();
    _taxCtrl = TextEditingController();
    _currencyCtrl = TextEditingController();
    _vatRateCtrl = TextEditingController();
    _pinCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _taxCtrl.dispose();
    _currencyCtrl.dispose();
    _vatRateCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() => _logoPath = pickedFile.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<SettingsBloc>()..add(LoadSettings()),
      child: Scaffold(
        appBar: AppBar(title: const Text('إعدادات المؤسسة والنظام')),
        body: BlocConsumer<SettingsBloc, SettingsState>(
          listener: (context, state) {
            if (state is SettingsLoaded) {
              _nameCtrl.text = state.settings.companyName;
              _phoneCtrl.text = state.settings.phone ?? '';
              _emailCtrl.text = state.settings.email ?? '';
              _addressCtrl.text = state.settings.address ?? '';
              _taxCtrl.text = state.settings.taxNumber ?? '';
              _currencyCtrl.text = state.settings.currency;
              _logoPath = state.settings.logoPath;
              _vatEnabled = state.settings.vatEnabled;
              _vatRateCtrl.text = state.settings.vatRate.toString();
              _biometricsEnabled = state.settings.biometricsEnabled;
              _pinCtrl.text = state.settings.quickPin ?? '';
            }
          },
          builder: (context, state) {
            if (state is SettingsLoading) return const Center(child: CircularProgressIndicator());
            return ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                _buildSectionTitle('بيانات الهوية'),
                _buildIdentityCard(),
                
                const SizedBox(height: 24),
                _buildSectionTitle('الأمان والوصول السريع'),
                _buildSecurityCard(),

                const SizedBox(height: 24),
                _buildSectionTitle('إعدادات الضريبة'),
                _buildVatCard(),

                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => _saveSettings(context),
                    child: const Text('حفظ كافة الإعدادات'),
                  ),
                ),

                const SizedBox(height: 24),
                _buildSectionTitle('الأمان والنسخ الاحتياطي'),
                _buildBackupCard(context),
                const SizedBox(height: 40),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildIdentityCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.grey[200],
                    backgroundImage: _logoPath != null ? FileImage(File(_logoPath!)) : null,
                    child: _logoPath == null ? const Icon(Icons.add_a_photo, size: 40, color: Colors.grey) : null,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'اسم الشركة/المحل *'), validator: (v) => v!.isEmpty ? 'الاسم مطلوب' : null),
              const SizedBox(height: 16),
              TextFormField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'رقم الهاتف'), keyboardType: TextInputType.phone),
              const SizedBox(height: 16),
              TextFormField(controller: _taxCtrl, decoration: const InputDecoration(labelText: 'الرقم الضريبي للمؤسسة')),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _currencyCtrl, 
                      decoration: const InputDecoration(labelText: 'رمز العملة'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // زر لاختيار الرمز الرسمي للريال السعودي
                  TextButton.icon(
                    onPressed: () => setState(() => _currencyCtrl.text = '﷼'),
                    icon: const Icon(Icons.currency_exchange),
                    label: const Text('استخدم الرمز الرسمي ﷼'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecurityCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            SwitchListTile(
              title: const Text('تفعيل الدخول بالبصمة / الوجه'),
              subtitle: const Text('يسمح بتسجيل الدخول السريع باستخدام الحماية الحيوية للجهاز'),
              value: _biometricsEnabled,
              onChanged: (v) async {
                final canUse = await sl<AuthService>().canUseBiometrics();
                if (canUse) {
                  setState(() => _biometricsEnabled = v);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('جهازك لا يدعم البصمة أو لم يتم إعدادها')));
                }
              },
            ),
            const Divider(),
            TextFormField(
              controller: _pinCtrl,
              decoration: const InputDecoration(
                labelText: 'رمز الدخول السريع (PIN)',
                hintText: 'أدخل 4 أرقام للدخول السريع',
                prefixIcon: Icon(Icons.lock_clock),
              ),
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVatCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            SwitchListTile(
              title: const Text('تفعيل ضريبة القيمة المضافة'),
              value: _vatEnabled,
              onChanged: (v) => setState(() => _vatEnabled = v),
            ),
            if (_vatEnabled)
              TextFormField(controller: _vatRateCtrl, decoration: const InputDecoration(labelText: 'نسبة الضريبة (%)', suffixText: '%'), keyboardType: TextInputType.number),
          ],
        ),
      ),
    );
  }

  Widget _buildBackupCard(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.cloud_upload, color: Colors.blue),
            title: const Text('تصدير نسخة احتياطية'),
            onTap: () async => await BackupService.exportBackup(),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.cloud_download, color: Colors.orange),
            title: const Text('استيراد نسخة احتياطية'),
            onTap: () => _confirmRestore(context),
          ),
        ],
      ),
    );
  }

  void _saveSettings(BuildContext context) {
    if (_formKey.currentState!.validate()) {
      context.read<SettingsBloc>().add(UpdateAppSettings(
        companyName: _nameCtrl.text,
        phone: _phoneCtrl.text,
        email: _emailCtrl.text,
        address: _addressCtrl.text,
        taxNumber: _taxCtrl.text,
        logoPath: _logoPath,
        currency: _currencyCtrl.text,
        vatEnabled: _vatEnabled,
        vatRate: double.tryParse(_vatRateCtrl.text) ?? 15.0,
        quickPin: _pinCtrl.text.isEmpty ? null : _pinCtrl.text,
        biometricsEnabled: _biometricsEnabled,
      ));
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ الإعدادات بنجاح')));
    }
  }

  void _confirmRestore(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد استعادة النسخة؟'),
        content: const Text('تحذير: استعادة نسخة احتياطية سيؤدي إلى مسح كافة البيانات الحالية. هل أنت متأكد؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await BackupService.importBackup();
              if (success) exit(0);
            },
            child: const Text('استيراد الآن', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Cairo', color: AppColors.primary)),
    );
  }
}
