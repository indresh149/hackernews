import 'package:flutter/widgets.dart';

/// Small helpers for adapting layouts between phone, tablet, and desktop
/// widths. Keeping breakpoints in one place avoids the usual problem of
/// magic-numbered MediaQuery checks scattered across pages.
class Breakpoints {
  Breakpoints._();
  static const double tablet = 600;
  static const double desktop = 1024;
}

extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;

  bool get isPhone => screenWidth < Breakpoints.tablet;
  bool get isTablet =>
      screenWidth >= Breakpoints.tablet && screenWidth < Breakpoints.desktop;
  bool get isDesktop => screenWidth >= Breakpoints.desktop;

  /// Picks one of three values based on the device class.
  T responsive<T>({required T phone, T? tablet, T? desktop}) {
    if (isDesktop) return desktop ?? tablet ?? phone;
    if (isTablet) return tablet ?? phone;
    return phone;
  }
}
