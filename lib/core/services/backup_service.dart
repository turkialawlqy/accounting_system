import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';

class BackupService {
  static Future<void> exportBackup() async {
    try {
      final dbFolder = await getApplicationSupportDirectory();
      final dbFile = File(p.join(dbFolder.path, 'accounting_system.sqlite'));

      if (await dbFile.exists()) {
        final now = DateTime.now();
        final backupName = 'backup_${now.year}${now.month}${now.day}_${now.hour}${now.minute}.sqlite';
        
        // مشاركة الملف باستخدام share_plus
        await Share.shareXFiles(
          [XFile(dbFile.path, name: backupName)],
          subject: 'نسخة احتياطية لنظام المحاسبة',
        );
      }
    } catch (e) {
      throw Exception('فشل تصدير النسخة الاحتياطية: $e');
    }
  }

  static Future<bool> importBackup() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any, // نستخدم any لأن بعض الأنظمة قد لا تتعرف على ملحق sqlite
      );

      if (result != null && result.files.single.path != null) {
        final selectedFile = File(result.files.single.path!);
        final dbFolder = await getApplicationSupportDirectory();
        final dbFile = File(p.join(dbFolder.path, 'accounting_system.sqlite'));

        // استبدال ملف قاعدة البيانات الحالي بالملف المختار
        await selectedFile.copy(dbFile.path);
        return true; // نجاح العملية
      }
      return false;
    } catch (e) {
      throw Exception('فشل استيراد النسخة الاحتياطية: $e');
    }
  }
}
