import 'package:flutter/material.dart';

const teal = Color(0xFF0F766E);
const tealSoft = Color(0xFFF0FDFA);
const danger = Color(0xFFB91C1C);

final _shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));

final appTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: teal, primary: teal),
  scaffoldBackgroundColor: const Color(0xFFF8FAFC),
  inputDecorationTheme: const InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(10))),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48), shape: _shape),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48), shape: _shape),
  ),
);