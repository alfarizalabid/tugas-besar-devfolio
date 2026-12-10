import 'package:flutter/material.dart';

// Warna merek DevFolio. Tetap sama pada tema terang dan gelap agar logo konsisten.
const Color kBrandColor = Color(0xFF2563EB);

// Logo DevFolio: kotak membulat dengan simbol kode "</>"
class BrandMark extends StatelessWidget {
  final double size;
  final bool inverted; // true: kotak putih dengan ikon berwarna (untuk latar berwarna)
  const BrandMark({super.key, this.size = 64, this.inverted = false});

  @override
  Widget build(BuildContext context) {
    final end = Color.lerp(kBrandColor, Colors.cyan, 0.4)!;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: inverted ? Colors.white : null,
        gradient: inverted
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [kBrandColor, end],
              ),
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: kBrandColor.withAlpha(70),
            blurRadius: size * 0.3,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: Icon(
        Icons.code_rounded,
        size: size * 0.56,
        color: inverted ? kBrandColor : Colors.white,
      ),
    );
  }
}