import 'package:flutter/material.dart';

abstract final class CareDesign {
  static const ink = Color(0xFF10243A);
  static const teal = Color(0xFF1755A6);
  static const navy = Color(0xFF102C50);
  static const canvas = Color(0xFFF3F6FA);
  static const muted = Color(0xFF586781);
  static const mint = Color(0xFFE3EFFB);
  static const line = Color(0xFFD8E2ED);

  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF102C50), Color(0xFF145975)],
  );

  static ThemeData get theme => ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: canvas,
        visualDensity: VisualDensity.standard,
        colorScheme: ColorScheme.fromSeed(
          seedColor: teal,
          primary: teal,
          surface: Colors.white,
        ),
        textTheme: ThemeData.light().textTheme.apply(
              bodyColor: ink,
              displayColor: ink,
            ),
        appBarTheme: const AppBarTheme(
          backgroundColor: canvas,
          foregroundColor: ink,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFFAFBFF),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: teal, width: 2),
          ),
          contentPadding: const EdgeInsets.all(18),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 56),
            textStyle:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 52),
            side: const BorderSide(color: line),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        ),
        chipTheme: ChipThemeData(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          selectedColor: mint,
          backgroundColor: Colors.white,
          side: const BorderSide(color: line),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 1,
          shadowColor: const Color(0x101D4480),
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: line),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: mint,
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        dividerTheme: const DividerThemeData(color: line, space: 32),
      );
}

class CareMark extends StatelessWidget {
  const CareMark({super.key, this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: CareDesign.teal,
            borderRadius: BorderRadius.circular(size * .3),
          ),
          child: Icon(
            Icons.health_and_safety_outlined,
            color: Colors.white,
            size: size * .6,
          ),
        ),
      );
}

/// Original code-native decorative visual; no remote image or personal metric.
class CareOrbit extends StatelessWidget {
  const CareOrbit({super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          width: 220,
          height: 220,
          child: CustomPaint(painter: _OrbitPainter()),
        ),
      );
}

class _OrbitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    for (final r in [98.0, 76.0]) {
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = const Color(0x337BA8FF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
    canvas.drawCircle(center, 53, Paint()..color = const Color(0xFFE3EFFB));
    final path = Path()
      ..moveTo(69, 110)
      ..lineTo(91, 110)
      ..lineTo(103, 88)
      ..lineTo(117, 133)
      ..lineTo(130, 110)
      ..lineTo(152, 110);
    canvas.drawPath(
      path,
      Paint()
        ..color = CareDesign.teal
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (final point in [
      const Offset(42, 66),
      const Offset(184, 143),
      const Offset(117, 12),
    ]) {
      canvas.drawCircle(point, 7, Paint()..color = const Color(0xFF90B5FF));
      canvas.drawCircle(point, 12, Paint()..color = const Color(0x2290B5FF));
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter oldDelegate) => false;
}

class AuthEmblem extends StatelessWidget {
  const AuthEmblem({super.key});
  @override
  Widget build(BuildContext context) => const Center(
        child: ExcludeSemantics(
          child: SizedBox(
            width: 144,
            height: 144,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFEDF3FF),
              ),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFE1EBFF),
                  ),
                  child: Center(child: CareMark(size: 52)),
                ),
              ),
            ),
          ),
        ),
      );
}
