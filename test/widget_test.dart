import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rahbar/main.dart';
import 'package:rahbar/services/connectivity_service.dart';
import 'package:rahbar/services/database_service.dart';
import 'package:rahbar/services/notification_service.dart';
import 'package:rahbar/services/sync_service.dart';

import 'package:rahbar/core/providers/theme_provider.dart';

void main() {
  testWidgets('Rahbar App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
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
        child: const RahbarApp(onboardingDone: true),
      ),
    );

    // Verify if Rahbar app is built
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
