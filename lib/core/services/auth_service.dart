import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import '../di/injection.dart';

class AuthService {
  final AppDatabase _db = sl<AppDatabase>();
  final LocalAuthentication _localAuth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  
  User? _currentUser;
  List<String> _permissions = [];

  User? get currentUser => _currentUser;

  Future<bool> login(String username, String password, {bool rememberMe = false}) async {
    final user = await _db.usersDao.login(username, password);
    if (user != null) {
      _currentUser = user;
      
      // تحميل الصلاحيات
      if (user.roleId != null) {
        final perms = await _db.rolesDao.getRolePermissions(user.roleId!);
        _permissions = perms.where((p) => p.isAllowed).map((p) => p.permissionKey).toList();
      } else if (user.role == 'admin') {
        _permissions = ['view_all_sales', 'view_all_reports', 'manage_users', 'manage_settings', 'manage_accounts'];
      }

      if (rememberMe) {
        await _secureStorage.write(key: 'saved_username', value: username);
        await _secureStorage.write(key: 'saved_password', value: password);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('remember_me', true);
      }
      
      return true;
    }
    return false;
  }

  Future<bool> loginWithPin(String pin) async {
    final settings = await _db.settingsDao.getSettings();
    if (settings?.quickPin != null && settings!.quickPin == pin) {
      final credentials = await getSavedCredentials();
      if (credentials['username'] != null && credentials['password'] != null) {
        return await login(credentials['username']!, credentials['password']!);
      }
    }
    return false;
  }

  Future<Map<String, String?>> getSavedCredentials() async {
    final username = await _secureStorage.read(key: 'saved_username');
    final password = await _secureStorage.read(key: 'saved_password');
    return {'username': username, 'password': password};
  }

  // تحديث: التحقق من دعم أي نوع من أنواع المصادقة الحيوية (بصمة، وجه، إلخ)
  Future<bool> canUseBiometrics() async {
    final bool canCheckBiometrics = await _localAuth.canCheckBiometrics;
    final bool isDeviceSupported = await _localAuth.isDeviceSupported();
    final List<BiometricType> availableBiometrics = await _localAuth.getAvailableBiometrics();
    
    // نعتبر الجهاز مدعوم إذا كان الهاردوير موجود أو هناك بصمات مسجلة فعلياً
    return isDeviceSupported && (canCheckBiometrics || availableBiometrics.isNotEmpty);
  }

  Future<bool> authenticateWithBiometrics() async {
    try {
      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'يرجى المصادقة للدخول إلى النظام المحاسبي',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false, // السماح بالوجه والـ PIN كبدائل عند الحاجة
          useErrorDialogs: true,
        ),
      );
      
      if (didAuthenticate) {
        final credentials = await getSavedCredentials();
        if (credentials['username'] != null && credentials['password'] != null) {
          return await login(credentials['username']!, credentials['password']!);
        }
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  bool hasPermission(String key) {
    if (isAdmin()) return true;
    return _permissions.contains(key);
  }

  bool isAdmin() => _currentUser?.role == 'admin';
  bool isAccountant() => _currentUser?.role == 'admin' || _currentUser?.role == 'accountant';

  void logout() {
    _currentUser = null;
    _permissions = [];
  }
}
