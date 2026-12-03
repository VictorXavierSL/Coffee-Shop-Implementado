import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Envolve [child] num app com o tema do Design System (claro ou escuro).
Widget themed(Widget child, {bool dark = false, bool reduceMotion = false}) => MaterialApp(
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Scaffold(body: child),
      ),
    );
