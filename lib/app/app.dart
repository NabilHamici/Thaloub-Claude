import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/home/home_screen.dart';
import 'theme/app_theme.dart';

/// Root application widget (M0.2 shell — Home entry).
class OsratounaApp extends StatelessWidget {
  const OsratounaApp({super.key, this.home});

  /// Override for tests.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      child: MaterialApp(
        title: 'Osratouna Fatha',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const <Locale>[
          Locale('ar'),
        ],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (BuildContext context, Widget? child) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          );
        },
        theme: AppTheme.light(),
        home: home ?? const HomeScreen(),
      ),
    );
  }
}
