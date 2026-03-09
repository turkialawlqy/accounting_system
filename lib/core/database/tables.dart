import 'package:drift/drift.dart';

// ─────────────────────────────────────────
// الحسابات المالية (الشجرة المحاسبية)
// ─────────────────────────────────────────
class Accounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get code => text().unique()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  IntColumn get parentId => integer().named('parent_id').nullable().references(Accounts, #id)();
  TextColumn get type => text()(); 
  BoolColumn get isGroup => boolean().withDefault(const Constant(true))();
  RealColumn get debitBalance => real().named('debit_balance').withDefault(const Constant(0.0))();
  RealColumn get creditBalance => real().named('credit_balance').withDefault(const Constant(0.0))();
  DateTimeColumn get createdAt => dateTime().named('created_at').withDefault(currentDateAndTime)();
}

// ─────────────────────────────────────────
// إعدادات الشركة / النظام
// ─────────────────────────────────────────
class AppSettings extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get companyName => text().named('company_name').withDefault(const Constant('اسم شركتك'))();
  TextColumn get phone => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get taxNumber => text().named('tax_number').nullable()();
  TextColumn get logoPath => text().named('logo_path').nullable()();
  TextColumn get currency => text().withDefault(const Constant('﷼'))();
  BoolColumn get vatEnabled => boolean().named('vat_enabled').withDefault(const Constant(true))();
  RealColumn get vatRate => real().named('vat_rate').withDefault(const Constant(15.0))();
  TextColumn get valuationMethod => text().named('valuation_method').withDefault(const Constant('WAC'))();
  
  // إعدادات الأمان
  TextColumn get quickPin => text().named('quick_pin').nullable()();
  BoolColumn get biometricsEnabled => boolean().named('biometrics_enabled').withDefault(const Constant(false))();
}

// ─────────────────────────────────────────
// المجموعات والأدوار
// ─────────────────────────────────────────
class Roles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 50)();
  TextColumn get description => text().nullable()();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
}

// ─────────────────────────────────────────
// الصلاحيات
// ─────────────────────────────────────────
class RolePermissions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get roleId => integer().named('role_id').references(Roles, #id)();
  TextColumn get permissionKey => text().named('permission_key')(); 
  BoolColumn get isAllowed => boolean().named('is_allowed').withDefault(const Constant(false))();
}

// ─────────────────────────────────────────
// المستخدمين
// ─────────────────────────────────────────
class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get username => text().withLength(min: 3, max: 50).unique()();
  TextColumn get password => text()(); 
  IntColumn get roleId => integer().named('role_id').nullable().references(Roles, #id)();
  TextColumn get role => text().withDefault(const Constant('vendor'))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  // إعدادات الأمان الخاصة بكل مستخدم
  TextColumn get quickPin => text().named('quick_pin').nullable()();
  BoolColumn get biometricsEnabled => boolean().named('biometrics_enabled').withDefault(const Constant(false))();

  DateTimeColumn get createdAt => dateTime().named('created_at').withDefault(currentDateAndTime)();
}

// ─────────────────────────────────────────
// السنوات المالية
// ─────────────────────────────────────────
class FiscalYears extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get startDate => dateTime().named('start_date')();
  DateTimeColumn get endDate => dateTime().named('end_date')();
  BoolColumn get isClosed => boolean().named('is_closed').withDefault(const Constant(false))();
}

// ─────────────────────────────────────────
// القيود اليومية
// ─────────────────────────────────────────
class JournalEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get fiscalYearId => integer().named('fiscal_year_id').references(FiscalYears, #id)();
  DateTimeColumn get date => dateTime().withDefault(currentDateAndTime)();
  TextColumn get description => text().nullable()();
  TextColumn get referenceType => text().named('reference_type').nullable()();
  IntColumn get referenceId => integer().named('reference_id').nullable()();
  BoolColumn get isPosted => boolean().named('is_posted').withDefault(const Constant(true))();
  IntColumn get createdBy => integer().named('created_by').nullable().references(Users, #id)();
}

class JournalEntryItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get entryId => integer().named('entry_id').references(JournalEntries, #id)();
  IntColumn get accountId => integer().named('account_id').references(Accounts, #id)();
  RealColumn get debit => real().withDefault(const Constant(0.0))();
  RealColumn get credit => real().withDefault(const Constant(0.0))();
  TextColumn get description => text().nullable()();
}

// ─────────────────────────────────────────
// الوحدات (Units)
// ─────────────────────────────────────────
class Units extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 50)(); // قطعة، درزن، كرتون
  TextColumn get code => text().nullable()(); // PC, DZ, BX
}

// ─────────────────────────────────────────
// سندات القبض والصرف
// ─────────────────────────────────────────
class Vouchers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get voucherNumber => text().named('voucher_number')();
  TextColumn get type => text()(); 
  DateTimeColumn get date => dateTime().withDefault(currentDateAndTime)();
  IntColumn get accountId => integer().named('account_id').references(Accounts, #id)();
  IntColumn get treasuryAccountId => integer().named('treasury_account_id').references(Accounts, #id)();
  RealColumn get amount => real()();
  TextColumn get paymentMethod => text().named('payment_method').withDefault(const Constant('نقد'))();
  TextColumn get description => text().nullable()();
  IntColumn get fiscalYearId => integer().named('fiscal_year_id').references(FiscalYears, #id)();
  IntColumn get createdBy => integer().named('created_by').nullable().references(Users, #id)();
}

// ─────────────────────────────────────────
// الجداول التشغيلية
// ─────────────────────────────────────────

class Customers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get phone => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get taxNumber => text().named('tax_number').nullable()();
  IntColumn get accountId => integer().named('account_id').nullable().references(Accounts, #id)();
  RealColumn get balance => real().withDefault(const Constant(0.0))();
  DateTimeColumn get createdAt => dateTime().named('created_at').withDefault(currentDateAndTime)();
}

class Suppliers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get phone => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get taxNumber => text().named('tax_number').nullable()();
  IntColumn get accountId => integer().named('account_id').nullable().references(Accounts, #id)();
  RealColumn get balance => real().withDefault(const Constant(0.0))();
  DateTimeColumn get createdAt => dateTime().named('created_at').withDefault(currentDateAndTime)();
}

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 50)();
  TextColumn get description => text().nullable()();
}

class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get barcode => text().nullable()();
  IntColumn get baseUnitId => integer().named('base_unit_id').nullable().references(Units, #id)(); // الوحدة الأساسية
  IntColumn get categoryId => integer().named('category_id').nullable().references(Categories, #id)();
  RealColumn get purchasePrice => real().named('purchase_price').withDefault(const Constant(0.0))();
  RealColumn get averageCost => real().named('average_cost').withDefault(const Constant(0.0))();
  RealColumn get salePrice => real().named('sale_price').withDefault(const Constant(0.0))();
  RealColumn get stock => real().withDefault(const Constant(0.0))(); // دائماً بالوحدة الأساسية
  RealColumn get minStock => real().named('min_stock').withDefault(const Constant(0.0))();
  IntColumn get accountId => integer().named('account_id').nullable().references(Accounts, #id)();
  
  // حقول التصنيع والبيع
  BoolColumn get canBeSold => boolean().named('can_be_sold').withDefault(const Constant(true))();
  BoolColumn get canBePurchased => boolean().named('can_be_purchased').withDefault(const Constant(true))();
  BoolColumn get isRawMaterial => boolean().named('is_raw_material').withDefault(const Constant(false))();
  BoolColumn get isFinishedGood => boolean().named('is_finished_good').withDefault(const Constant(false))();
  
  DateTimeColumn get createdAt => dateTime().named('created_at').withDefault(currentDateAndTime)();
}

class ProductUnits extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().named('product_id').references(Products, #id)();
  IntColumn get unitId => integer().named('unit_id').references(Units, #id)();
  RealColumn get conversionFactor => real().named('conversion_factor').withDefault(const Constant(1.0))(); // مثلاً 12 للدرزن
  RealColumn get salePrice => real().named('sale_price').nullable()(); // سعر بيع خاص بهذه الوحدة
  RealColumn get purchasePrice => real().named('purchase_price').nullable()(); // سعر شراء خاص بهذه الوحدة
  TextColumn get barcode => text().nullable()(); // باركود خاص بهذه الوحدة
}

// ─────────────────────────────────────────
// نظام التصنيع (Manufacturing)
// ─────────────────────────────────────────

class Boms extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().named('product_id').references(Products, #id)();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get description => text().nullable()();
  BoolColumn get isActive => boolean().named('is_active').withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().named('created_at').withDefault(currentDateAndTime)();
}

class BomItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bomId => integer().named('bom_id').references(Boms, #id)();
  IntColumn get materialId => integer().named('material_id').references(Products, #id)();
  RealColumn get quantity => real()(); 
  IntColumn get unitId => integer().named('unit_id').nullable().references(Units, #id)(); // الوحدة المستخدمة في التصنيع
}

class ProductionOrders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get orderNumber => text().named('order_number')();
  IntColumn get bomId => integer().named('bom_id').references(Boms, #id)();
  IntColumn get productId => integer().named('product_id').references(Products, #id)(); 
  RealColumn get quantityToProduce => real().named('quantity_to_produce')();
  RealColumn get quantityProduced => real().named('quantity_produced').withDefault(const Constant(0.0))();
  IntColumn get unitId => integer().named('unit_id').nullable().references(Units, #id)(); // الوحدة المنتجة
  DateTimeColumn get date => dateTime().withDefault(currentDateAndTime)();
  TextColumn get status => text().withDefault(const Constant('pending'))(); 
  RealColumn get totalCost => real().named('total_cost').withDefault(const Constant(0.0))();
  IntColumn get fiscalYearId => integer().named('fiscal_year_id').nullable().references(FiscalYears, #id)();
  IntColumn get createdBy => integer().named('created_by').nullable().references(Users, #id)();
}

// ─────────────────────────────────────────
// المبيعات والمشتريات
// ─────────────────────────────────────────

class SaleInvoices extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get invoiceNumber => text().named('invoice_number')();
  IntColumn get customerId => integer().named('customer_id').nullable().references(Customers, #id)();
  DateTimeColumn get date => dateTime().withDefault(currentDateAndTime)();
  RealColumn get subtotal => real().withDefault(const Constant(0.0))();
  RealColumn get discount => real().withDefault(const Constant(0.0))();
  RealColumn get tax => real().withDefault(const Constant(0.0))();
  RealColumn get total => real().withDefault(const Constant(0.0))();
  RealColumn get paid => real().withDefault(const Constant(0.0))();
  RealColumn get remaining => real().withDefault(const Constant(0.0))();
  TextColumn get status => text().withDefault(const Constant('مدفوعة'))();
  TextColumn get notes => text().nullable()();
  IntColumn get fiscalYearId => integer().named('fiscal_year_id').nullable().references(FiscalYears, #id)();
  IntColumn get createdBy => integer().named('created_by').nullable().references(Users, #id)();

  // ZATCA Metadata
  TextColumn get uuid => text().named('uuid').nullable()();
  TextColumn get invoiceHash => text().named('invoice_hash').nullable()();
  TextColumn get previousInvoiceHash => text().named('previous_invoice_hash').nullable()();
  IntColumn get invoiceCounter => integer().named('invoice_counter').nullable()();
}

class SaleInvoiceItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get invoiceId => integer().named('invoice_id').references(SaleInvoices, #id)();
  IntColumn get productId => integer().named('product_id').references(Products, #id)();
  IntColumn get unitId => integer().named('unit_id').nullable().references(Units, #id)(); // الوحدة المختارة
  RealColumn get conversionFactor => real().named('conversion_factor').withDefault(const Constant(1.0))(); // حفظ المعامل وقت البيع
  RealColumn get quantity => real()();
  RealColumn get price => real()();
  RealColumn get costPrice => real().named('cost_price').withDefault(const Constant(0.0))();
  RealColumn get discount => real().withDefault(const Constant(0.0))();
  RealColumn get total => real()();
}

class PurchaseInvoices extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get invoiceNumber => text().named('invoice_number')();
  IntColumn get supplierId => integer().named('supplier_id').nullable().references(Suppliers, #id)();
  DateTimeColumn get date => dateTime().withDefault(currentDateAndTime)();
  RealColumn get subtotal => real().withDefault(const Constant(0.0))();
  RealColumn get discount => real().withDefault(const Constant(0.0))();
  RealColumn get tax => real().withDefault(const Constant(0.0))();
  RealColumn get total => real().withDefault(const Constant(0.0))();
  RealColumn get paid => real().withDefault(const Constant(0.0))();
  RealColumn get remaining => real().withDefault(const Constant(0.0))();
  TextColumn get status => text().withDefault(const Constant('مدفوعة'))();
  TextColumn get notes => text().nullable()();
  IntColumn get fiscalYearId => integer().named('fiscal_year_id').nullable().references(FiscalYears, #id)();
  IntColumn get createdBy => integer().named('created_by').nullable().references(Users, #id)();
}

class PurchaseInvoiceItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get invoiceId => integer().named('invoice_id').references(PurchaseInvoices, #id)();
  IntColumn get productId => integer().named('product_id').references(Products, #id)();
  IntColumn get unitId => integer().named('unit_id').nullable().references(Units, #id)(); // الوحدة المختارة
  RealColumn get conversionFactor => real().named('conversion_factor').withDefault(const Constant(1.0))(); // حفظ المعامل وقت الشراء
  RealColumn get quantity => real()();
  RealColumn get remainingQuantity => real().named('remaining_quantity').withDefault(const Constant(0.0))();
  RealColumn get price => real()();
  RealColumn get discount => real().withDefault(const Constant(0.0))();
  RealColumn get total => real()();
}

class Payments extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()();
  TextColumn get referenceType => text().named('reference_type').nullable()();
  IntColumn get referenceId => integer().named('reference_id').nullable()();
  IntColumn get customerId => integer().named('customer_id').nullable().references(Customers, #id)();
  IntColumn get supplierId => integer().named('supplier_id').nullable().references(Suppliers, #id)();
  RealColumn get amount => real()();
  TextColumn get method => text().withDefault(const Constant('نقدي'))();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get date => dateTime().withDefault(currentDateAndTime)();
  IntColumn get fiscalYearId => integer().named('fiscal_year_id').nullable().references(FiscalYears, #id)();
}

// ─────────────────────────────────────────
// نظام الموظفين والرواتب (Payroll System)
// ─────────────────────────────────────────

class Employees extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get employeeNumber => text().named('employee_number').unique()();
  TextColumn get phone => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get position => text().nullable()(); // المسمى الوظيفي
  DateTimeColumn get joinDate => dateTime().named('join_date').nullable()();
  RealColumn get basicSalary => real().named('basic_salary').withDefault(const Constant(0.0))();
  IntColumn get accountId => integer().named('account_id').nullable().references(Accounts, #id)(); // حساب الموظف في الدليل المحاسبي
  BoolColumn get isActive => boolean().named('is_active').withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().named('created_at').withDefault(currentDateAndTime)();
}

class SalarySlips extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get employeeId => integer().named('employee_id').references(Employees, #id)();
  IntColumn get month => integer()();
  IntColumn get year => integer()();
  DateTimeColumn get date => dateTime().withDefault(currentDateAndTime)();
  RealColumn get totalAllowances => real().named('total_allowances').withDefault(const Constant(0.0))();
  RealColumn get totalDeductions => real().named('total_deductions').withDefault(const Constant(0.0))();
  RealColumn get netSalary => real().named('net_salary').withDefault(const Constant(0.0))();
  TextColumn get status => text().withDefault(const Constant('مسودة'))(); // مسودة، معتمد، مدفوع
  IntColumn get journalEntryId => integer().named('journal_entry_id').nullable().references(JournalEntries, #id)();
  IntColumn get fiscalYearId => integer().named('fiscal_year_id').nullable().references(FiscalYears, #id)();
}

class SalarySlipItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get salarySlipId => integer().named('salary_slip_id').references(SalarySlips, #id)();
  TextColumn get name => text()(); // بدل سكن، خصم غياب، الخ
  RealColumn get amount => real()();
  TextColumn get type => text()(); // allowance (بدل) or deduction (استقطاع)
}
