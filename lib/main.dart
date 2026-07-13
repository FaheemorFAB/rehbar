import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'services/connectivity_service.dart';
import 'services/database_service.dart';
import 'services/notification_service.dart';
import 'services/sync_service.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/theme_provider.dart';
import 'presentation/app_shell.dart';
import 'features/onboarding/onboarding_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  final prefs = await SharedPreferences.getInstance();
  final onboardingDone = prefs.getBool('onboarding_complete') ?? false;

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => ConnectivityService()),
        ChangeNotifierProvider(create: (_) => NotificationService()),
        ChangeNotifierProvider(create: (_) => DatabaseService()),
        ChangeNotifierProvider(
          create: (context) => SyncService(
            context.read<ConnectivityService>(),
            context.read<NotificationService>(),
          ),
        ),
      ],
      child: RahbarApp(onboardingDone: onboardingDone),
    ),
  );
}

class RahbarApp extends StatefulWidget {
  final bool onboardingDone;
  const RahbarApp({super.key, required this.onboardingDone});

  @override
  State<RahbarApp> createState() => _RahbarAppState();
}

class _RahbarAppState extends State<RahbarApp> {
  late bool _showOnboarding;

  @override
  void initState() {
    super.initState();
    _showOnboarding = !widget.onboardingDone;
  }

  void _completeOnboarding() => setState(() => _showOnboarding = false);

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    return MaterialApp(
      title: 'Rahbar — AI Farm Intelligence',
      debugShowCheckedModeBanner: false,
      themeMode: themeProvider.themeMode,
      theme: RTheme.light(),
      darkTheme: RTheme.dark(),
      home: _showOnboarding
          ? OnboardingScreen(onComplete: _completeOnboarding)
          : const AppShell(),
    );
  }
}
