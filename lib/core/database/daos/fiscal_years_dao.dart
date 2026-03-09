import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables.dart';

part 'fiscal_years_dao.g.dart';

@DriftAccessor(tables: [FiscalYears, JournalEntries, JournalEntryItems, Accounts])
class FiscalYearsDao extends DatabaseAccessor<AppDatabase> with _$FiscalYearsDaoMixin {
  FiscalYearsDao(super.db);

  Future<List<FiscalYear>> getAllYears() => select(fiscalYears).get();

  Future<FiscalYear?> getActiveYear() =>
      (select(fiscalYears)..where((y) => y.isClosed.equals(false))).getSingleOrNull();

  Future<int> insertYear(FiscalYearsCompanion year) =>
      into(fiscalYears).insert(year);

  Future<void> closeYear(int yearId) async {
    await (update(fiscalYears)..where((y) => y.id.equals(yearId)))
        .write(const FiscalYearsCompanion(isClosed: Value(true)));
  }

  Future<void> initDefaultYear() async {
    final existing = await select(fiscalYears).get();
    if (existing.isNotEmpty) return;

    final now = DateTime.now();
    await insertYear(FiscalYearsCompanion(
      name: Value(now.year.toString()),
      startDate: Value(DateTime(now.year, 1, 1)),
      endDate: Value(DateTime(now.year, 12, 31)),
      isClosed: const Value(false),
    ));
  }

  /// إغلاق السنة المالية الحالية وترحيل الأرصدة لسنة جديدة
  Future<void> closeAndOpenNewYear(int currentYearId, String newYearName, DateTime newStartDate, DateTime newEndDate) async {
    await transaction(() async {
      // 1. الحصول على جميع الحسابات وأرصدتها الحالية
      final allAccounts = await db.accountsDao.getAllAccounts();
      
      // 2. إنشاء السنة المالية الجديدة
      final newYearId = await insertYear(FiscalYearsCompanion(
        name: Value(newYearName),
        startDate: Value(newStartDate),
        endDate: Value(newEndDate),
        isClosed: const Value(false),
      ));

      // 3. إنشاء قيد الإغلاق في السنة الحالية (تصفير حسابات الإيرادات والمصروفات في الأرباح والخسائر)
      // ملاحظة: هذا تبسيط، عادة يتم إقفال الإيرادات والمصروفات في حساب "ملخص الدخل" ثم ترحيل الصافي للأرباح المبقاة
      // هنا سنحسب الصافي ونرحله مباشرة لحساب حقوق ملكية (رأس المال أو أرباح مبقاة)
      
      double totalRevenue = 0;
      double totalExpenses = 0;
      
      final closingItems = <JournalEntryItemsCompanion>[];
      
      for (final acc in allAccounts) {
        if (acc.isGroup) continue;
        
        double balance = acc.debitBalance - acc.creditBalance;
        if (balance == 0) continue;

        if (acc.type == 'Revenue' || acc.type == 'Expenses') {
          // قيد إقفال: عكس الرصيد الحالي لتصفيره
          closingItems.add(JournalEntryItemsCompanion(
            accountId: Value(acc.id),
            debit: Value(balance < 0 ? balance.abs() : 0.0),
            credit: Value(balance > 0 ? balance : 0.0),
            description: Value('إقفال حساب ${acc.name} لعام $newYearName'),
          ));
          
          if (acc.type == 'Revenue') totalRevenue += balance.abs(); // الرصيد دائن عادة
          if (acc.type == 'Expenses') totalExpenses += balance; // الرصيد مدين عادة
        }
      }

      double netProfit = totalRevenue - totalExpenses;
      if (netProfit != 0) {
        // ترحيل صافي الربح/الخسارة لحساب رأس المال (أو الأرباح المبقاة)
        final capitalAcc = allAccounts.firstWhere((a) => a.code == '3101');
        closingItems.add(JournalEntryItemsCompanion(
          accountId: Value(capitalAcc.id),
          debit: Value(netProfit < 0 ? netProfit.abs() : 0.0),
          credit: Value(netProfit > 0 ? netProfit : 0.0),
          description: Value('ترحيل صافي ربح/خسارة العام'),
        ));
      }

      if (closingItems.isNotEmpty) {
        await db.journalEntriesDao.createEntry(
          fiscalYearId: currentYearId,
          description: 'قيد إغلاق السنة المالية $currentYearId',
          items: closingItems,
        );
      }

      // 4. إغلاق السنة الحالية رسمياً
      await closeYear(currentYearId);

      // 5. إنشاء القيد الافتتاحي في السنة الجديدة (للأصول والخصوم وحقوق الملكية فقط)
      final openingItems = <JournalEntryItemsCompanion>[];
      for (final acc in allAccounts) {
        if (acc.isGroup) continue;
        if (acc.type == 'Revenue' || acc.type == 'Expenses') continue;

        // الرصيد بعد الإقفال (بالنسبة للأصول والخصوم يبقى كما هو)
        double balance = acc.debitBalance - acc.creditBalance;
        
        // إذا كان حساب رأس المال، نضيف له صافي الربح الذي تم ترحيله في الخطوة السابقة
        if (acc.code == '3101') balance += netProfit;

        if (balance == 0) continue;

        openingItems.add(JournalEntryItemsCompanion(
          accountId: Value(acc.id),
          debit: Value(balance > 0 ? balance : 0.0),
          credit: Value(balance < 0 ? balance.abs() : 0.0),
          description: Value('رصيد افتتاحي - سنة $newYearName'),
        ));
      }

      if (openingItems.isNotEmpty) {
        await db.journalEntriesDao.createEntry(
          fiscalYearId: newYearId,
          description: 'قيد افتتاحي للسنة المالية $newYearName',
          items: openingItems,
        );
      }
    });
  }
}
