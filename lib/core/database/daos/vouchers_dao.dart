import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables.dart';

part 'vouchers_dao.g.dart';

@DriftAccessor(tables: [Vouchers])
class VouchersDao extends DatabaseAccessor<AppDatabase> with _$VouchersDaoMixin {
  VouchersDao(super.db);

  Future<List<Voucher>> getAllVouchers() =>
      (select(vouchers)..orderBy([(v) => OrderingTerm.desc(v.date)])).get();

  Stream<List<Voucher>> watchAllVouchers() =>
      (select(vouchers)..orderBy([(v) => OrderingTerm.desc(v.date)])).watch();

  Future<int> createVoucher(VouchersCompanion voucher) async {
    return await transaction(() async {
      final fiscalYear = await db.fiscalYearsDao.getActiveYear();
      if (fiscalYear == null) throw Exception('لا توجد سنة مالية مفتوحة');

      final id = await into(vouchers).insert(voucher.copyWith(
        fiscalYearId: Value(fiscalYear.id),
      ));

      // إنشاء القيد المحاسبي المرتبط بالسند آلياً
      final isReceipt = voucher.type.value == 'receipt';
      
      await db.journalEntriesDao.createEntry(
        fiscalYearId: fiscalYear.id,
        description: '${isReceipt ? "سند قبض" : "سند صرف"} رقم ${voucher.voucherNumber.value}',
        referenceType: 'voucher',
        referenceId: id,
        items: [
          // الطرف الأول (الصندوق أو البنك)
          JournalEntryItemsCompanion(
            accountId: voucher.treasuryAccountId,
            debit: Value(isReceipt ? voucher.amount.value : 0.0),
            credit: Value(isReceipt ? 0.0 : voucher.amount.value),
          ),
          // الطرف الثاني (الحساب المقابل: عميل، مورد، مصروف، إلخ)
          JournalEntryItemsCompanion(
            accountId: voucher.accountId,
            debit: Value(isReceipt ? 0.0 : voucher.amount.value),
            credit: Value(isReceipt ? voucher.amount.value : 0.0),
          ),
        ],
      );

      return id;
    });
  }
}
