import '../database/app_database.dart';
import '../di/injection.dart';

class SettingsService {
  final AppDatabase _db = sl<AppDatabase>();

  Future<AppSetting?> getSettings() => _db.settingsDao.getSettings();

  Future<void> updateSettings(AppSettingsCompanion settings) => 
      _db.settingsDao.updateSettings(settings);
}
