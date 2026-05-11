import 'package:flutter/material.dart';

/// Brand palette. The orange and cream are pulled directly from
/// `news.ycombinator.com` so the app feels recognisable as HN.
class AppColors {
  AppColors._();

  static const Color hnOrange = Color(0xFFFF6600);
  static const Color hnOrangeDark = Color(0xFFE65C00);
  static const Color hnCream = Color(0xFFF6F6EF);

  // Comment thread depth colours — used as left borders so nested replies
  // can be visually scanned without reading every header. Cycle through
  // these as depth grows.
  static const List<Color> threadDepthColors = <Color>[
    Color(0xFFFF6600),
    Color(0xFF2A9D8F),
    Color(0xFF8E44AD),
    Color(0xFF3498DB),
    Color(0xFFE67E22),
    Color(0xFF16A085),
  ];

  static Color depthColor(int depth) =>
      threadDepthColors[depth % threadDepthColors.length];
}
