import 'package:flutter/material.dart';

/// Palet resmi bilangaja.com.
/// Aksen utama tetap solid (koin), sisanya lembut dan transparan.
class AppColors {
  AppColors._();

  // Latar pastel "langit pagi".
  static const sky = Color(0xFFCFE8FF);
  static const lilacMist = Color(0xFFE6D9FF);
  static const peachMist = Color(0xFFFFE3D6);

  // Mode gelap indigo.
  static const nightTop = Color(0xFF1B1838);
  static const nightMid = Color(0xFF2E2260);
  static const nightBottom = Color(0xFF4A2F6B);

  // Aksen.
  static const lilac = Color(0xFF8B7CFF);
  static const lilacDeep = Color(0xFF5C4AC8);
  static const coin = Color(0xFFFFD66B);
  static const mint = Color(0xFF5EDDB0);
  static const mintDeep = Color(0xFF1F7A5E);
  static const peach = Color(0xFFFF9E7A);
  static const peachDeep = Color(0xFFAC4A28);

  // Teks.
  static const ink = Color(0xFF23213A);
  static const inkMuted = Color(0xFF5B5675);
  static const lightText = Color(0xFFF7F2FF);
  static const lightMuted = Color(0xFFD5CCE8);

  // Semantik.
  static const income = mint;
  static const expense = lilac;
  static const warning = peach;
  static const error = Color(0xFFC43D5A);
  static const success = mint;

  // Permukaan.
  static const paper = Color(0xFFF7F2FF);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceDark = Color(0xFF241C45);
  static const outline = Color(0xFFD8CFF0);

  // Alias lama yang masih dipakai beberapa widget.
  static const coral = lilac;
  static const muted = inkMuted;
}
