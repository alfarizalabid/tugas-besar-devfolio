import 'package:flutter/material.dart';
import '../widgets/brand_mark.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();

  late final Animation<double> _fade =
      CurvedAnimation(parent: _c, curve: const Interval(0.0, 0.5, curve: Curves.easeOut));
  late final Animation<double> _scale = Tween<double>(begin: 0.7, end: 1.0)
      .animate(CurvedAnimation(parent: _c, curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack)));
  late final Animation<double> _textFade =
      CurvedAnimation(parent: _c, curve: const Interval(0.4, 1.0, curve: Curves.easeOut));
  late final Animation<Offset> _textSlide = Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero)
      .animate(CurvedAnimation(parent: _c, curve: const Interval(0.4, 1.0, curve: Curves.easeOut)));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // Simbol kode yang tersebar samar di latar
  Widget _symbol(String text, Alignment alignment, double size) {
    return Align(
      alignment: alignment,
      child: Text(
        text,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.bold,
          color: Colors.white.withAlpha(34),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Color.lerp(scheme.primary, Colors.black, 0.45)!;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [scheme.primary, dark],
          ),
        ),
        child: Stack(children: [
          FadeTransition(
            opacity: _fade,
            child: Stack(children: [
              _symbol('</>', const Alignment(-0.85, -0.8), 56),
              _symbol('{ }', const Alignment(0.85, -0.55), 48),
              _symbol('#', const Alignment(-0.7, 0.55), 64),
              _symbol('( )', const Alignment(0.8, 0.7), 44),
              _symbol(';', const Alignment(0.1, -0.92), 52),
              _symbol('=>', const Alignment(-0.2, 0.9), 40),
            ]),
          ),
          Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              FadeTransition(
                opacity: _fade,
                child: ScaleTransition(scale: _scale, child: const BrandMark(size: 96, inverted: true)),
              ),
              const SizedBox(height: 24),
              FadeTransition(
                opacity: _textFade,
                child: SlideTransition(
                  position: _textSlide,
                  child: Column(children: const [
                    Text(
                      'DevFolio',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Catat progres. Bangun portofolio.',
                      style: TextStyle(fontSize: 16, color: Colors.white70),
                    ),
                  ]),
                ),
              ),
            ]),
          ),
          const Align(
            alignment: Alignment(0, 0.85),
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white70),
            ),
          ),
        ]),
      ),
    );
  }
}