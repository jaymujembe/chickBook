import 'package:flutter/material.dart';

/// Every colour used in chickBook (from the AgriPulse design).
/// Rule: never type a hex colour inside a screen. Add it here and use its name.
class AppColors {
  AppColors._();

  // Brand
  static const primary = Color(0xFF047857); // main buttons, active tabs
  static const primaryDark = Color(0xFF065F46); // dark green header banners
  static const amber = Color(0xFFF59E0B); // alerts, money, deadlines
  static const amberDark = Color(0xFFD97706);
  static const emerald = Color(0xFF10B981); // healthy, completed

  // Surfaces and text
  static const canvas = Color(0xFFF8FAFC); // screen background
  static const card = Color(0xFFFFFFFF);
  static const border = Color(0xFFE2E8F0);
  static const chipBackground = Color(0xFFF1F5F9);
  static const ink = Color(0xFF0F172A); // main text and big numbers
  static const slateText = Color(0xFF475569);
  static const mutedText = Color(0xFF64748B); // captions and small labels

  // Status colours and their soft backgrounds
  static const red = Color(0xFFEF4444);
  static const redText = Color(0xFFDC2626);
  static const redTint = Color(0xFFFEF2F2);
  static const blue = Color(0xFF3B82F6);
  static const blueTint = Color(0xFFEFF6FF);
  static const greenTint = Color(0xFFECFDF5);
  static const amberTint = Color(0xFFFFFBEB);
  static const rose = Color(0xFFF43F5E);
  static const roseTint = Color(0xFFFFF1F2);

  // Named by meaning, so a screen says what the colour is for
  static const mortality = red;
  static const mortalityTint = redTint;
  static const vaccine = blue;
  static const vaccineTint = blueTint;
  static const feed = emerald;
    static const mint = Color(0xFF6EE7B7); // bright green text on dark green
  static const feedTint = greenTint;
  static const money = amber;
  static const moneyTint = amberTint;
  static const culling = rose;
  static const cullingTint = roseTint;
}
