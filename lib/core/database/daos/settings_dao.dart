import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables.dart';

part 'settings_dao.g.dart';

@DriftAccessor(tables: [AppSettings])
class SettingsDao extends DatabaseAccessor<AppDatabase> with _$SettingsDaoMixin {
  SettingsDao(super.db);

  Future<AppSetting?> getSettings() => select(appSettings).getSingleOrNull();

  Future<void> updateSettings(AppSettingsCompanion settings) async {
    final current = await getSettings();
    if (current == null) {
      await into(appSettings).insert(settings);
    } else {
      await (update(appSettings)..where((t) => t.id.equals(current.id))).write(settings);
    }
  }

  Future<void> initDefaultSettings() async {
    final current = await getSettings();
    if (current == null) {
      await into(appSettings).insert(const AppSettingsCompanion(
        companyName: Value('مؤسسة أعمالي'),
        currency: Value('﷼'),
        vatEnabled: Value(true),
        vatRate: Value(15.0),
        valuationMethod: Value('WAC'),
      ));
    }
  }
}
