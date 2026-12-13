import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; 
import 'ui/main_navigation.dart';

void main() {
  runApp(const StroyCalcApp());
}

class StroyCalcApp extends StatelessWidget {
  const StroyCalcApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'СтройКальк360',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        
        // ИСПРАВЛЕНО: Применяем шрифт напрямую (без конфликта TextTheme)
        fontFamily: GoogleFonts.inter().fontFamily,
        
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          primary: Colors.blue.shade700,
          secondary: Colors.green.shade600,
        ),
        
        appBarTheme: AppBarTheme(
          centerTitle: true,
          elevation: 0,
          backgroundColor: Colors.white,
          foregroundColor: Colors.blue.shade700,
          titleTextStyle: GoogleFonts.inter(
            color: Colors.blue.shade700,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        
        // ИСПРАВЛЕНО: Заменено на CardThemeData (требование нового Flutter)
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey.shade300),
          ),
        ),
        
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            textStyle: GoogleFonts.inter(fontWeight: FontWeight.bold),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          labelStyle: GoogleFonts.inter(),
        ),
      ),
      home: const MainNavigation(),
    );
  }
}