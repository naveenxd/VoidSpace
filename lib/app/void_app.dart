import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../ui/splash/splash_screen.dart';
import '../ui/theme/theme_provider.dart';
import '../ui/theme/vs_theme.dart';
import '../ui/vault_model.dart';

class VoidApp extends StatelessWidget {
  const VoidApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        // Created on first use, after the splash has opened the database.
        ChangeNotifierProvider(create: (_) => VaultModel()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, tp, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'VoidSpace',
          themeMode: tp.themeMode,
          theme: buildVsTheme(Brightness.light),
          darkTheme: buildVsTheme(Brightness.dark),
          home: const SplashScreen(),
        ),
      ),
    );
  }
}
