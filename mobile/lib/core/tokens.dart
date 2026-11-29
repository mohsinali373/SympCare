import 'package:flutter/material.dart';

/// Design tokens: a calm clinical palette built on pine green, warm paper and
/// a clay accent. Status colours are reserved for attention levels only.
abstract final class Palette {
  static const paper = Color(0xFFF4F1EA);
  static const paperDeep = Color(0xFFEAE4D8);
  static const surface = Color(0xFFFFFDF9);
  static const ink = Color(0xFF15241F);
  static const inkSoft = Color(0xFF34443E);
  static const muted = Color(0xFF5B6A63);
  static const pine = Color(0xFF1E4B41);
  static const pineDeep = Color(0xFF12322B);
  static const sage = Color(0xFF7FA593);
  static const sageWash = Color(0xFFDCE7E0);
  static const clay = Color(0xFFB0603B);
  static const clayWash = Color(0xFFF3E3D9);
  static const line = Color(0x1A15241F);
  static const lineStrong = Color(0x2E15241F);

  static const low = Color(0xFF2F6B52);
  static const moderate = Color(0xFF9A6410);
  static const high = Color(0xFFA23B2C);
  static const urgentWash = Color(0xFFF7E1DC);
  static const infoWash = Color(0xFFE4ECE7);

  /// Colour for the n-th attention level of [count] levels returned by the API.
  static Color level(int index, int count) {
    if (index < 0) return muted;
    if (count <= 1 || index == 0) return low;
    if (index >= count - 1) return high;
    return moderate;
  }
}

abstract final class Space {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const section = 48.0;
  static const maxContent = 1200.0;
  static const wideBreakpoint = 900.0;
  static const compactBreakpoint = 640.0;
}

abstract final class Radii {
  static const sm = Radius.circular(12);
  static const md = Radius.circular(18);
  static const lg = Radius.circular(26);
  static const pill = Radius.circular(999);
}

abstract final class Motion {
  static const press = Duration(milliseconds: 120);
  static const hover = Duration(milliseconds: 220);
  static const reveal = Duration(milliseconds: 520);
  static const page = Duration(milliseconds: 340);
  static const stagger = Duration(milliseconds: 60);
  static const curve = Curves.easeOutCubic;
}

abstract final class Shadows {
  static const soft = [
    BoxShadow(color: Color(0x0A15241F), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x1215241F), blurRadius: 28, offset: Offset(0, 14)),
  ];
  static const lifted = [
    BoxShadow(color: Color(0x0F15241F), blurRadius: 4, offset: Offset(0, 2)),
    BoxShadow(color: Color(0x1C15241F), blurRadius: 40, offset: Offset(0, 22)),
  ];
}
