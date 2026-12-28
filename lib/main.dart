import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';

final ValueNotifier<ThemeMode> nehaThemeMode =
    ValueNotifier<ThemeMode>(ThemeMode.light);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NehaApp());
}

class NehaApp extends StatelessWidget {
  const NehaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final lightScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFEC4899),
      secondary: const Color(0xFF8B5CF6),
      tertiary: const Color(0xFF06B6D4),
      brightness: Brightness.light,
    );

    final darkScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFF472B6),
      secondary: const Color(0xFFA78BFA),
      tertiary: const Color(0xFF22D3EE),
      brightness: Brightness.dark,
    );

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: nehaThemeMode,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'Neha',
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
              scrolledUnderElevation: 1,
            ),
            navigationBarTheme: NavigationBarThemeData(
              backgroundColor: const Color(0xFFFFEDF4),
              indicatorColor: const Color(0xFFFBCFE8),
              iconTheme: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return const IconThemeData(color: Color(0xFFBE185D));
                }
                return const IconThemeData(color: Color(0xFF70425A));
              }),
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFBE185D),
                  );
                }
                return const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF70425A),
                );
              }),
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
              scrolledUnderElevation: 1,
            ),
            navigationBarTheme: NavigationBarThemeData(
              backgroundColor: const Color(0xFF1E0E1C),
              indicatorColor: const Color(0xFF831843),
              iconTheme: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return const IconThemeData(color: Color(0xFFF9A8D4));
                }
                return const IconThemeData(color: Color(0xFFC4A1B5));
              }),
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFF9A8D4),
                  );
                }
                return const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFC4A1B5),
                );
              }),
            ),
          ),
          home: const SplashScreen(),
        );
      },
    );
  }
}
