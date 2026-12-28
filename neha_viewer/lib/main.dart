import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';

final ValueNotifier<ThemeMode> viewerThemeMode =
    ValueNotifier<ThemeMode>(ThemeMode.light);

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

    final darkScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFF472B6),
      secondary: const Color(0xFFA78BFA),
      brightness: Brightness.dark,
    );

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: viewerThemeMode,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'Neha Viewer',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: lightScheme,
            scaffoldBackgroundColor: const Color(0xFFFFF5F8),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFFFFEBF2),
              foregroundColor: Color(0xFF3B0724),
              elevation: 0,
            ),
            navigationBarTheme: const NavigationBarThemeData(
              backgroundColor: Color(0xFFFFEDF4),
              indicatorColor: Color(0xFFFBCFE8),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: darkScheme,
            scaffoldBackgroundColor: const Color(0xFF130912),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF200F1E),
              foregroundColor: Color(0xFFFCE7F3),
              elevation: 0,
            ),
            navigationBarTheme: const NavigationBarThemeData(
              backgroundColor: Color(0xFF1E0E1C),
              indicatorColor: Color(0xFF831843),
            ),
          ),
          home: const ViewerSplashScreen(),
        );
      },
    );
  }
}
