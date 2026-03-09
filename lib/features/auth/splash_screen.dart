import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/injection.dart';
import '../../core/database/app_database.dart';
import 'login_page.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    
    _controller.forward();

    // تشغيل تهيئة البيانات في الخلفية
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // وقت بداية التشغيل لضمان بقاء الشعار فترة كافية
    final startTime = DateTime.now();

    try {
      final db = sl<AppDatabase>();
      
      // تنفيذ العمليات الثقيلة هنا بدلاً من main.dart
      // هذه العمليات لن تعطل تشغيل التطبيق لأنها تجري بينما الواجهة ظاهرة
      await db.accountsDao.initDefaultAccounts();
      await db.fiscalYearsDao.initDefaultYear();
      await db.rolesDao.initDefaultRoles();
      await db.usersDao.initDefaultAdmin();
      await db.settingsDao.initDefaultSettings();
      
    } catch (e) {
      debugPrint('Error during initialization: $e');
    }

    // حساب الوقت المنقضي لضمان عدم الانتقال السريع جداً (أقل من 2 ثانية)
    final elapsed = DateTime.now().difference(startTime);
    if (elapsed.inSeconds < 2) {
      await Future.delayed(Duration(seconds: 2 - elapsed.inSeconds));
    }

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  image: const DecorationImage(
                    image: AssetImage('assets/logo.png'),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'نظام المحاسبة الشامل',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Cairo',
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'إدارة ذكية لأعمالك',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                  fontFamily: 'Cairo',
                ),
              ),
              const SizedBox(height: 48),
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
