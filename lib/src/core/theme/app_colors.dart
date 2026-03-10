import 'package:flutter/material.dart';

/// ClaWallet dark theme color tokens.
///
/// All values match the M1 UI spec Section 5.1.
abstract final class AppColors {
  // ── Primary ──
  static const primary = Color(0xFF6C5CE7);
  static const primaryContainer = Color(0xFF1E1640);
  static const onPrimary = Color(0xFFFFFFFF);
  static const onPrimaryContainer = Color(0xFFD4CCFF);

  // ── Secondary ──
  static const secondary = Color(0xFFA29BFE);
  static const secondaryContainer = Color(0xFF2D2547);
  static const onSecondary = Color(0xFF1A1A2E);

  // ── Surface ──
  static const surface = Color(0xFF1A1A2E);
  static const surfaceContainer = Color(0xFF242442);
  static const surfaceContainerHigh = Color(0xFF2D2D52);
  static const onSurface = Color(0xFFE8E8F0);
  static const onSurfaceVariant = Color(0xFF9A9AB0);

  // ── Outline ──
  static const outline = Color(0xFF3D3D5C);
  static const outlineVariant = Color(0xFF2D2D4A);

  // ── Semantic: Error ──
  static const error = Color(0xFFFF6B6B);
  static const onError = Color(0xFFFFFFFF);
  static const errorContainer = Color(0xFF3D1515);

  // ── Semantic: Success ──
  static const success = Color(0xFF51CF66);
  static const successContainer = Color(0xFF153D1C);

  // ── Semantic: Warning ──
  static const warning = Color(0xFFFFD43B);
  static const warningContainer = Color(0xFF3D3415);
  static const onWarning = Color(0xFF1A1A2E);
}
