import 'package:flutter/material.dart';

/// Design tokens for light and dark appearance. Neutral and brand colours are
/// getters that follow [Palette.dark]; the app rebuilds when it changes.
abstract final class Palette {
  static bool dark = false;

  static Color _pick(int light, int night) => Color(dark ? night : light);

  static Color get paper => _pick(0xFFF2EFE7, 0xFF08110F);
  static Color get paperDeep => _pick(0xFFE7E0D2, 0xFF0E1C19);
  static Color get surface => _pick(0xFFFFFDF8, 0xFF12211D);
  static Color get ink => _pick(0xFF132420, 0xFFEAF3EF);
  static Color get inkSoft => _pick(0xFF31423C, 0xFFC4D3CC);
  static Color get muted => _pick(0xFF56665F, 0xFF91A49C);
  static Color get pine => _pick(0xFF1E4B41, 0xFF74C9AB);
  static Color get pineDeep => _pick(0xFF12322B, 0xFF0F2A24);
  static Color get onPine => _pick(0xFFFFFFFF, 0xFF06201A);
  static Color get sage => _pick(0xFF7FA593, 0xFF4F8A74);
  static Color get sageWash => _pick(0xFFDCE7E0, 0xFF1B3832);
  static Color get clay => _pick(0xFFB0603B, 0xFFE8916A);
  static Color get clayWash => _pick(0xFFF3E3D9, 0xFF3A2219);
  static Color get line => _pick(0x1A132420, 0x1FFFFFFF);
  static Color get lineStrong => _pick(0x2E132420, 0x33FFFFFF);
  static Color get glassTint => _pick(0x8CFFFFFF, 0x59172A25);
  static Color get glassEdge => _pick(0xE6FFFFFF, 0x40FFFFFF);
  static Color get fieldFill => _pick(0xB3FFFFFF, 0x33FFFFFF);

  static Color get low => _pick(0xFF2F6B52, 0xFF5FCB98);
  static Color get moderate => _pick(0xFF9A6410, 0xFFE8AE4A);
  static Color get high => _pick(0xFFA23B2C, 0xFFF27B67);
  static Color get urgentWash => _pick(0xFFF7E1DC, 0xFF3B1D19);
  static Color get infoWash => _pick(0xD9E4ECE7, 0xB3163029);

  /// Hero blocks stay deep green in both modes so white text always reads.
  static const heroStart = Color(0xFF0B2520);
  static const heroMid = Color(0xFF1B4A3F);
  static const heroEnd = Color(0xFF2E6656);
  static const heroText = Color(0xFFFFFFFF);
  static const heroMuted = Color(0xCCFFFFFF);
  static const heroAccent = Color(0xFFBFE3D2);
  static const accentGlow = Color(0xFFE8916A);

  /// Colours of the slowly moving background fields.
  static List<Color> get aurora => dark
      ? const [Color(0xFF1F6F5A), Color(0xFF7A3A20), Color(0xFF16505C), Color(0xFF3E5A2C)]
      : const [Color(0xFF9CCBB4), Color(0xFFEFB08C), Color(0xFF8FC3C0), Color(0xFFE9D7A8)];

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
  static const railCollapsed = 84.0;
  static const railExpanded = 256.0;
}

/// Wide screens render the whole UI at 80% (like browser zoom 80%) so more
/// fits on screen; phones stay at 100% for legibility.
abstract final class Display {
  static const wideScale = .8;
  static const scaleFromWidth = 900.0;
}

abstract final class Radii {
  static const sm = Radius.circular(12);
  static const md = Radius.circular(18);
  static const lg = Radius.circular(28);
  static const pill = Radius.circular(999);
}

abstract final class Motion {
  static const press = Duration(milliseconds: 120);
  static const hover = Duration(milliseconds: 220);
  static const morph = Duration(milliseconds: 420);
  static const reveal = Duration(milliseconds: 620);
  static const page = Duration(milliseconds: 420);
  static const fill = Duration(milliseconds: 1100);
  static const stagger = Duration(milliseconds: 70);
  static const curve = Curves.easeOutCubic;
  static const spring = Curves.easeOutBack;
}

abstract final class Shadows {
  static List<BoxShadow> get soft => [
        BoxShadow(color: Palette.dark ? const Color(0x66000000) : const Color(0x0D132420), blurRadius: 2, offset: const Offset(0, 1)),
        BoxShadow(color: Palette.dark ? const Color(0x80000000) : const Color(0x14132420), blurRadius: 32, offset: const Offset(0, 16)),
      ];
  static List<BoxShadow> get lifted => [
        BoxShadow(color: Palette.dark ? const Color(0x80000000) : const Color(0x12132420), blurRadius: 6, offset: const Offset(0, 3)),
        BoxShadow(color: Palette.dark ? const Color(0x99000000) : const Color(0x24132420), blurRadius: 48, offset: const Offset(0, 26)),
      ];
}
