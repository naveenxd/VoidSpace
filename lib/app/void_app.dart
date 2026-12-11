import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../ui/theme/theme_provider.dart';
import '../ui/theme/void_theme.dart';
import '../ui/home/home_screen.dart';
import '../ui/share/share_loader_screen.dart';
import '../ui/onboarding/onboarding_screen.dart';
import '../ui/splash/splash_screen.dart';

class VoidApp extends StatelessWidget {
  const VoidApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'VoidSpace',
            themeMode: themeProvider.themeMode,
            theme: _buildThemeData(VoidTheme.light),
            darkTheme: _buildThemeData(VoidTheme.dark),
            initialRoute: '/',
            routes: {
              '/': (_) => const SplashScreen(),
              '/onboarding': (_) => const OnboardingScreen(),
              '/home': (_) => const HomeScreen(),
              '/share': (_) => const ShareLoaderScreen(),
            },
          );
        },
      ),
    );
  }

  ThemeData _buildThemeData(VoidTheme t) {
    return ThemeData(
      brightness: t.brightness,
      scaffoldBackgroundColor: t.bgPrimary,
      colorScheme: ColorScheme(
        brightness: t.brightness,
        primary: t.accent,
        onPrimary: t.isDark ? Colors.black : Colors.white,
        secondary: t.saffron,
        onSecondary: t.isDark ? Colors.black : Colors.white,
        error: t.danger,
        onError: Colors.white,
        surface: t.bgCard,
        onSurface: t.textPrimary,
      ),
      dividerColor: t.borderSubtle,
      useMaterial3: true,
    );
  }
}
