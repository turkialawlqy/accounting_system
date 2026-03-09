import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables.dart';

part 'payroll_dao.g.dart';

@DriftAccessor(tables: [Employees, SalarySlips, SalarySlipItems])
class PayrollDao extends DatabaseAccessor<AppDatabase> with _$PayrollDaoMixin {
  PayrollDao(AppDatabase db) : super(db);

  // ─────────────────────────────────────────
  // الموظفين (Employees)
  // ─────────────────────────────────────────

  Future<List<Employee>> getAllEmployees() => select(employees).get();

  Stream<List<Employee>> watchAllEmployees() => select(employees).watch();

  Future<int> insertEmployee(EmployeesCompanion employee) =>
      into(employees).insert(employee);

  Future<bool> updateEmployee(Employee employee) =>
      update(employees).replace(employee);

  Future<int> deleteEmployee(int id) =>
      (delete(employees)..where((t) => t.id.equals(id))).go();

  Future<Employee?> getEmployeeById(int id) =>
      (select(employees)..where((t) => t.id.equals(id))).getSingleOrNull();

  // ─────────────────────────────────────────
  // مسيرات الرواتب (Salary Slips)
  // ─────────────────────────────────────────

  Future<List<SalarySlip>> getAllSalarySlips() => select(salarySlips).get();

  Stream<List<SalarySlip>> watchSalarySlipsWithDetails() {
    return select(salarySlips).join([
      innerJoin(employees, employees.id.equalsExp(salarySlips.employeeId)),
    ]).watch().map((rows) {
      return rows.map((row) => row.readTable(salarySlips)).toList();
    });
  }

  Future<int> createSalarySlip(SalarySlipsCompanion slip, List<SalarySlipItemsCompanion> items) async {
    return transaction(() async {
      final slipId = await into(salarySlips).insert(slip);
      for (var item in items) {
        await into(salarySlipItems).insert(item.copyWith(salarySlipId: Value(slipId)));
      }
      return slipId;
    });
  }

  Future<void> deleteSalarySlip(int id) async {
    await transaction(() async {
      await (delete(salarySlipItems)..where((t) => t.salarySlipId.equals(id))).go();
      await (delete(salarySlips)..where((t) => t.id.equals(id))).go();
    });
  }

  Future<List<SalarySlipItem>> getSalarySlipItems(int slipId) =>
      (select(salarySlipItems)..where((t) => t.salarySlipId.equals(slipId))).get();

  Future<void> updateSalarySlipStatus(int id, String status, {int? journalEntryId}) {
    return (update(salarySlips)..where((t) => t.id.equals(id))).write(
      SalarySlipsCompanion(
        status: Value(status),
        journalEntryId: journalEntryId != null ? Value(journalEntryId) : const Value.absent(),
      ),
    );
  }
}
