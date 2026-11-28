import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/core/theme.dart';
import 'package:inmonode/features/iam/presentation/email_link.dart';
import 'package:inmonode/features/iam/presentation/session_view_model.dart';
import 'package:inmonode/features/main/app_entry.dart';

void main() {
  // Clean Web URLs (/verify-email instead of /#/verify-email), as the account emails expect.
  usePathUrlStrategy();
  setupDependencies();
  registerFontLicenses();
  runApp(const MainApp());
}

/// The bundled Josefin Sans is under the SIL Open Font License, which travels with the app.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Josefin Sans'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    TextTheme textTheme = const TextTheme();
    return MaterialApp(
      title: 'InmoNode',
      debugShowCheckedModeBanner: false,
      theme: MaterialTheme(textTheme).light(),
      darkTheme: MaterialTheme(textTheme).dark(),
      // Material's own texts (date picker, text selection menu, tooltips) in Latin American Spanish.
      locale: const Locale('es', '419'),
      supportedLocales: const [Locale('es', '419'), Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // On Web the app can open at /verify-email?token=... or /reset-password?token=...;
      // any route lands on the app entry.
      onGenerateInitialRoutes: (initialRoute) => [
        _entryRoute(EmailLink.from(Uri.tryParse(initialRoute))),
      ],
      onGenerateRoute: (_) => _entryRoute(null),
    );
  }

  static Route<void> _entryRoute(EmailLink? emailLink) {
    return MaterialPageRoute(
      settings: const RouteSettings(name: '/'),
      builder: (_) => AppEntry(
        sessionViewModel: getIt<SessionViewModel>(),
        emailLink: emailLink,
      ),
    );
  }
}
