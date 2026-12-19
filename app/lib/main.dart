import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui/main_navigation.dart';
import 'ui/welcome_pro_screen.dart';

final ValueNotifier<ThemeMode> themeModeNotifier =
    ValueNotifier(ThemeMode.system);

Future<void> loadThemeMode() async {
  final prefs = await SharedPreferences.getInstance();
  final mode = prefs.getString('theme_mode') ?? 'system';
  switch (mode) {
    case 'light':
      themeModeNotifier.value = ThemeMode.light;
      break;
    case 'dark':
      themeModeNotifier.value = ThemeMode.dark;
      break;
    default:
      themeModeNotifier.value = ThemeMode.system;
  }
}

Future<void> saveThemeMode(ThemeMode mode) async {
  final prefs = await SharedPreferences.getInstance();
  final str = mode == ThemeMode.light
      ? 'light'
      : (mode == ThemeMode.dark ? 'dark' : 'system');
  await prefs.setString('theme_mode', str);
  themeModeNotifier.value = mode;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadThemeMode();
  runApp(const StroyCalcApp());
}

class StroyCalcApp extends StatefulWidget {
  const StroyCalcApp({super.key});
  @override
  State<StroyCalcApp> createState() => _StroyCalcAppState();
}

class _StroyCalcAppState extends State<StroyCalcApp> {
  static const double _radius = 16;

  bool _checkingWelcome = true;
  bool _showWelcome = false;

  @override
  void initState() {
    super.initState();
    _checkWelcome();
  }

  Future<void> _checkWelcome() async {
    final prefs = await SharedPreferences.getInstance();
    final shown = prefs.getBool('welcome_shown') ?? false;
    if (mounted) {
      setState(() {
        _showWelcome = !shown;
        _checkingWelcome = false;
      });
    }
  }

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: Colors.blue,
      brightness: brightness,
      primary: isDark ? Colors.blue.shade300 : Colors.blue.shade700,
      secondary: isDark ? Colors.green.shade300 : Colors.green.shade600,
      surface: isDark ? const Color(0xFF1E1E1E) : Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Inter',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isDark ? const Color(0xFF121212) : null,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: isDark ? Colors.blue.shade200 : Colors.blue.shade700,
        titleTextStyle: TextStyle(
          fontFamily: 'Inter',
          color: isDark ? Colors.blue.shade200 : Colors.blue.shade700,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: isDark ? const Color(0xFF1E1E1E) : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radius),
          side: BorderSide(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide(
            color: isDark ? Colors.grey.shade600 : Colors.grey.shade400,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide(
            color: isDark ? Colors.blue.shade300 : Colors.blue.shade700,
            width: 1.5,
          ),
        ),
        filled: isDark,
        fillColor: isDark ? const Color(0xFF2A2A2A) : null,
        labelStyle: TextStyle(
          fontFamily: 'Inter',
          color: isDark ? Colors.grey.shade400 : null,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.bold,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radius),
        ),
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : null,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : null,
      ),
      dividerTheme: DividerThemeData(
        color: isDark ? Colors.grey.shade800 : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'СтройКальк360',
          debugShowCheckedModeBanner: false,
          theme: _buildTheme(Brightness.light),
          darkTheme: _buildTheme(Brightness.dark),
          themeMode: mode,
          home: _checkingWelcome
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : (_showWelcome
                  ? WelcomeProScreen(
                      onDone: () => setState(() => _showWelcome = false),
                    )
                  : const MainNavigation()),
        );
      },
    );
  }
}