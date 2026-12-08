import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'controllers/accessibility_controller.dart';
import 'controllers/account_controller.dart';
import 'controllers/auth_controller.dart';
import 'controllers/companion_controller.dart';
import 'controllers/conversion_controller.dart';
import 'controllers/map_controller.dart';
import 'controllers/notification_controller.dart';
import 'controllers/profile_controller.dart';
import 'controllers/registration_controller.dart';
import 'controllers/report_controller.dart';
import 'controllers/uld_controller.dart';
import 'core/widgets/phone_frame.dart';
import 'core/widgets/role_guard.dart';
import 'models/user_account.dart';
import 'pages/auth/auth_splash_page.dart';
import 'pages/auth/login_page.dart';
import 'pages/auth/onboarding_page.dart';
import 'pages/auth/register_page.dart';
import 'pages/auth/welcome_page.dart';
import 'pages/companions/companion_home_page.dart';
import 'pages/companions/companions_page.dart';
import 'pages/navigation/campus_map_page.dart';
import 'pages/profile/complete_profile_page.dart';
import 'pages/profile/home_page.dart';
import 'pages/profile/profile_page.dart';
import 'pages/reports/campus_reports_page.dart';
import 'pages/uld/uld_dashboard_page.dart';

/// Root widget Difa+.
class DifaPlusApp extends StatelessWidget {
  const DifaPlusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => RegistrationController()),
        ChangeNotifierProvider(create: (_) => AuthController()),
        ChangeNotifierProvider(create: (_) => ProfileController()),
        ChangeNotifierProvider(create: (_) => AccessibilityController()),
        ChangeNotifierProvider(create: (_) => MapController()),
        ChangeNotifierProvider(create: (_) => AccountController()),
        ChangeNotifierProvider(create: (_) => UldController()),
        ChangeNotifierProvider(create: (_) => ReportController()),
        ChangeNotifierProvider(create: (_) => CompanionController()),
        ChangeNotifierProvider(create: (_) => ConversionController()),
        ChangeNotifierProvider(create: (_) => NotificationController()),
      ],
      child: Consumer<AccessibilityController>(
        builder: (context, accessibility, _) {
          return MaterialApp(
            title: 'Difa+',
            debugShowCheckedModeBanner: false,
            locale: const Locale('id', 'ID'),
            supportedLocales: const [
              Locale('id', 'ID'),
              Locale('en', 'US'),
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: accessibility.currentTheme,
            builder: (context, child) =>
                PhoneFrame(child: child ?? const SizedBox.shrink()),
            initialRoute: '/',
            routes: {
              '/': (_) => const AuthSplashPage(),
              '/welcome': (_) => const WelcomePage(),
              '/login': (_) => const LoginPage(),
              '/register': (_) => const RegisterPage(),
              '/profile': (_) => const ProfilePage(),
              '/home': (_) => const RoleGuard(
                    allowedRoles: {UserRole.mahasiswa},
                    redirectTo: '/companion-home',
                    child: HomePage(),
                  ),
              '/companion-home': (_) => const RoleGuard(
                    allowedRoles: {UserRole.pendamping},
                    redirectTo: '/home',
                    child: CompanionHomePage(),
                  ),
              '/uld': (_) => const RoleGuard(
                    allowedRoles: {UserRole.uld},
                    redirectTo: '/welcome',
                    child: UldDashboardPage(),
                  ),
              '/campus-map': (_) => const CampusMapPage(),
              '/map': (_) => const CampusMapPage(),
              '/onboarding': (_) => const OnboardingPage(),
              '/complete-profile': (_) => const CompleteProfilePage(),
              '/reports': (_) => const CampusReportsPage(),
              '/companions': (_) => const CompanionsPage(),
            },
          );
        },
      ),
    );
  }
}