import 'package:flutter/material.dart';
import 'package:drift/drift.dart' hide Column; // تم إخفاء Column لتجنب التعارض مع Flutter
import 'package:intl/intl.dart';
import '../../core/di/injection.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';

class FiscalYearsPage extends StatefulWidget {
  const FiscalYearsPage({super.key});

  @override
  State<FiscalYearsPage> createState() => _FiscalYearsPageState();
}

class _FiscalYearsPageState extends State<FiscalYearsPage> {
  List<FiscalYear> _years = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadYears();
  }

  Future<void> _loadYears() async {
    setState(() => _isLoading = true);
    final db = sl<AppDatabase>();
    final years = await db.fiscalYearsDao.getAllYears();
    setState(() {
      _years = years;
      _isLoading = false;
    });
  }

  void _showAddYearDialog() {
    final nameCtrl = TextEditingController(text: DateTime.now().year.toString());
    DateTime startDate = DateTime(DateTime.now().year, 1, 1);
    DateTime endDate = DateTime(DateTime.now().year, 12, 31);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('إضافة سنة مالية جديدة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'اسم السنة'),
              ),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('تاريخ البداية'),
                subtitle: Text(DateFormat('yyyy-MM-dd').format(startDate)),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: startDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => startDate = picked);
                },
              ),
              ListTile(
                title: const Text('تاريخ النهاية'),
                subtitle: Text(DateFormat('yyyy-MM-dd').format(endDate)),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: endDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => endDate = picked);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                final db = sl<AppDatabase>();
                await db.fiscalYearsDao.insertYear(FiscalYearsCompanion(
                  name: Value(nameCtrl.text),
                  startDate: Value(startDate),
                  endDate: Value(endDate),
                ));
                Navigator.pop(ctx);
                _loadYears();
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  void _showCloseAndOpenNewYearDialog(FiscalYear currentYear) {
    final newYearNameCtrl = TextEditingController(text: (int.parse(currentYear.name) + 1).toString());
    DateTime newStartDate = currentYear.endDate.add(const Duration(days: 1));
    DateTime newEndDate = DateTime(newStartDate.year, 12, 31);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('إغلاق ${currentYear.name} وفتح سنة جديدة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('سيتم تصفير حسابات الإيرادات والمصروفات وترحيل الأرصدة الافتتاحية للسنة الجديدة.'),
                const SizedBox(height: 16),
                TextFormField(
                  controller: newYearNameCtrl,
                  decoration: const InputDecoration(labelText: 'اسم السنة الجديدة'),
                ),
                ListTile(
                  title: const Text('تاريخ بداية السنة الجديدة'),
                  subtitle: Text(DateFormat('yyyy-MM-dd').format(newStartDate)),
                ),
                ListTile(
                  title: const Text('تاريخ نهاية السنة الجديدة'),
                  subtitle: Text(DateFormat('yyyy-MM-dd').format(newEndDate)),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: newEndDate,
                      firstDate: newStartDate,
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => newEndDate = picked);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () async {
                setState(() => _isLoading = true);
                try {
                  final db = sl<AppDatabase>();
                  await db.fiscalYearsDao.closeAndOpenNewYear(
                    currentYear.id,
                    newYearNameCtrl.text,
                    newStartDate,
                    newEndDate,
                  );
                  Navigator.pop(ctx);
                  _loadYears();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم إغلاق السنة وترحيل الأرصدة بنجاح'), backgroundColor: Colors.green),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('خطأ أثناء الترحيل: $e'), backgroundColor: Colors.red),
                  );
                } finally {
                  setState(() => _isLoading = false);
                }
              },
              child: const Text('ترحيل وإغلاق', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('السنوات المالية')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: _years.length,
              itemBuilder: (context, index) {
                final year = _years[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    title: Text(year.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                        '${DateFormat('yyyy-MM-dd').format(year.startDate)} إلى ${DateFormat('yyyy-MM-dd').format(year.endDate)}'),
                    trailing: year.isClosed
                        ? const Chip(label: Text('مغلقة'), backgroundColor: Colors.grey)
                        : ElevatedButton(
                            onPressed: () => _showCloseAndOpenNewYearDialog(year),
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                            child: const Text('إغلاق وترحيل', style: TextStyle(color: Colors.white, fontSize: 12)),
                          ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddYearDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}
