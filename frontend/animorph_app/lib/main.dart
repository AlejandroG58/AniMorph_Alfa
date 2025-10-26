import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
// Usar imports con package para consistencia:
import 'package:animorph_app/providers/auth_provider.dart';
import 'package:animorph_app/providers/image_provider.dart';
import 'package:animorph_app/screens/splash_screen.dart';
import 'package:animorph_app/screens/login_screen.dart';
import 'package:animorph_app/screens/register_screen.dart';
import 'package:animorph_app/screens/home_screen.dart';
import 'package:animorph_app/theme/app_theme.dart';

void main() {
  runApp(const AniMorphApp());
}

class AniMorphApp extends StatelessWidget {
  const AniMorphApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        ChangeNotifierProvider<AnimeImagesProvider>(create: (_) => AnimeImagesProvider()),
      ],
      child: MaterialApp(
        title: 'AniMorph',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        debugShowCheckedModeBanner: false,
        initialRoute: '/splash',
        routes: {
          '/splash': (context) => const SplashScreen(),
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/home': (context) => const HomeScreen(),
        },
      ),
    );
  }
}
