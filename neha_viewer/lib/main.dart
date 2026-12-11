import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NehaViewerApp());
}

class NehaViewerApp extends StatelessWidget {
  const NehaViewerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final lightScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFEC4899),
      secondary: const Color(0xFF8B5CF6),
      brightness: Brightness.light,
    );

    return MaterialApp(
      title: 'Neha Viewer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: lightScheme,
        scaffoldBackgroundColor: const Color(0xFFFFF5F8),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFFEBF2),
          foregroundColor: Color(0xFF3B0724),
          elevation: 0,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFFFFEDF4),
          indicatorColor: const Color(0xFFFBCFE8),
        ),
      ),
      home: const ViewerSplashScreen(),
    );
  }
}
