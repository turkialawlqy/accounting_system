import 'package:drift/drift.dart';
import '../database/app_database.dart';
import '../error/failures.dart';

class PayrollRepository {
  final AppDatabase db;

  PayrollRepository(this.db);

  // ─────────────────────────────────────────
  // Employees
  // ─────────────────────────────────────────

  Future<List<Employee>> getAllEmployees() async {
    try {
      return await db.payrollDao.getAllEmployees();
    } catch (e) {
      throw DatabaseFailure('فشل في جلب الموظفين: $e');
    }
  }

  Stream<List<Employee>> watchAllEmployees() => db.payrollDao.watchAllEmployees();

  Future<int> addEmployee(EmployeesCompanion employee) async {
    try {
      return await db.payrollDao.insertEmployee(employee);
    } catch (e) {
      throw DatabaseFailure('فشل في إضافة الموظف: $e');
    }
  }

  Future<bool> updateEmployee(Employee employee) async {
    try {
      return await db.payrollDao.updateEmployee(employee);
    } catch (e) {
      throw DatabaseFailure('فشل في تحديث بيانات الموظف: $e');
    }
  }

  Future<int> deleteEmployee(int id) async {
    try {
      return await db.payrollDao.deleteEmployee(id);
    } catch (e) {
      throw DatabaseFailure('فشل في حذف الموظف: $e');
    }
  }

  // ─────────────────────────────────────────
  // Salary Slips
  // ─────────────────────────────────────────

  Stream<List<SalarySlip>> watchSalarySlips() => db.payrollDao.watchSalarySlipsWithDetails();

  Future<int> createSalarySlip(SalarySlipsCompanion slip, List<SalarySlipItemsCompanion> items) async {
    try {
      return await db.payrollDao.createSalarySlip(slip, items);
    } catch (e) {
      throw DatabaseFailure('فشل في إنشاء مسير الرواتب: $e');
    }
  }

  Future<void> deleteSalarySlip(int id) async {
    try {
      await db.payrollDao.deleteSalarySlip(id);
    } catch (e) {
      throw DatabaseFailure('فشل في حذف مسير الرواتب: $e');
    }
  }

  Future<List<SalarySlipItem>> getSalarySlipItems(int slipId) async {
    try {
      return await db.payrollDao.getSalarySlipItems(slipId);
    } catch (e) {
      throw DatabaseFailure('فشل في جلب تفاصيل الراتب: $e');
    }
  }

  Future<void> postSalarySlip(int id) async {
    try {
      // هنا يمكن إضافة منطق لإنشاء قيد محاسبي تلقائي عند اعتماد الراتب
      await db.payrollDao.updateSalarySlipStatus(id, 'معتمد');
    } catch (e) {
      throw DatabaseFailure('فشل في اعتماد مسير الرواتب: $e');
    }
  }
}
