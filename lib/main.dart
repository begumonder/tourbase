import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/app_config.dart';
import 'providers/auth_provider.dart';
import 'providers/ticket_provider.dart';
import 'providers/company_provider.dart';
import 'providers/agency_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/tour_provider.dart';
import 'providers/employee_provider.dart';
import 'providers/payment_provider.dart';
import 'providers/dt/dt_ticket_provider.dart';
import 'providers/dt/dt_agency_provider.dart';
import 'providers/dt/dt_payment_provider.dart';
import 'providers/dt/dt_employee_provider.dart';
import 'providers/dt/dt_tour_provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'router/app_router.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  await dotenv.load(fileName: ".env");
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('tr'), Locale('ru')],
      path: 'assets/translations',
      fallbackLocale: const Locale('tr'),
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => TicketProvider()),
          ChangeNotifierProvider(create: (_) => CompanyProvider()),
          ChangeNotifierProvider(create: (_) => AgencyProvider()),
          ChangeNotifierProvider(create: (_) => TourProvider()),
          ChangeNotifierProvider(create: (_) => EmployeeProvider()),
          ChangeNotifierProvider(create: (_) => PaymentProvider()),
          // DT Providers
          ChangeNotifierProvider(create: (_) => DtTicketProvider()),
          ChangeNotifierProvider(create: (_) => DtAgencyProvider()),
          ChangeNotifierProvider(create: (_) => DtTourProvider()),
          ChangeNotifierProvider(create: (_) => DtEmployeeProvider()),
          ChangeNotifierProvider(create: (_) => DtPaymentProvider()),
        ],
        child: const FethiyeHolidayApp(),
      ),
    ),
  );
}

class FethiyeHolidayApp extends StatelessWidget {
  const FethiyeHolidayApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final authProvider = context.watch<AuthProvider>();

    return MaterialApp.router(
      title: 'TourBase',
      debugShowCheckedModeBanner: false,
      themeMode: themeProvider.themeMode,
      theme: AppConfig.lightTheme,
      darkTheme: AppConfig.darkTheme,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      routerConfig: AppRouter.router(authProvider),
    );
  }
}
