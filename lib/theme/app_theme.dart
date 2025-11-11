import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const Color iOSBlue = Color(0xFF007AFF);
  static const Color iOSGray = Color(0xFF8E8E93);
  static const Color iOSSeparator = Color(0xFFE5E5EA);
  static const Color iOSGroupedBg = Color(0xFFF2F2F7);

  // Tema anterior sencillo, por si quieres volver rápido
  static final ThemeData classicTheme = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
    useMaterial3: true,
  );

  static final ThemeData appleTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: Colors.white,
    colorScheme: ColorScheme.fromSeed(
      seedColor: iOSBlue,
      brightness: Brightness.light,
      primary: iOSBlue,
      secondary: iOSBlue,
      surface: Colors.white,
      outline: iOSSeparator,
    ),
    // AppBar minimalista, sin sombra
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: Colors.black,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
      iconTheme: IconThemeData(color: Colors.black),
    ),
    // Botones con bordes suaves y azul iOS
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: iOSBlue,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.black,
        side: const BorderSide(color: iOSSeparator),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: const TextStyle(fontWeight: FontWeight.w500),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: iOSBlue,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    // Tarjetas sin sombra, con borde sutil
    cardTheme: CardTheme(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: iOSSeparator),
      ),
      margin: const EdgeInsets.symmetric(vertical: 8),
    ),
    // ListTile más aireado y sin densidad
    listTileTheme: const ListTileThemeData(
      iconColor: Colors.black,
      textColor: Colors.black,
      dense: false,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    ),
    // Chips para horarios: look "grouped"
    chipTheme: ChipThemeData(
      backgroundColor: iOSGroupedBg,
      labelStyle: const TextStyle(color: Colors.black),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      deleteIconColor: iOSGray,
    ),
    // Campos de texto con bordes suaves
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: iOSSeparator),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: iOSSeparator),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: iOSBlue, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    // Barra inferior estilo iOS (iconos grises y azul al seleccionar)
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: iOSBlue,
      unselectedItemColor: iOSGray,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
      showSelectedLabels: false,
      showUnselectedLabels: false,
    ),
    dividerTheme: const DividerThemeData(color: iOSSeparator, thickness: 1),
  );
}
