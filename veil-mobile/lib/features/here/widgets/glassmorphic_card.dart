// GlassmorphicCard — Frosted glass overlay card used throughout the HERE section
// Uses dart:ui ImageFilter.blur for the blur effect (no external package needed)

import 'dart:ui';
import 'package:flutter/material.dart';

class GlassmorphicCard extends StatelessWidget {
  final Widget child;
  final double blur;
  final double opacity;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color? tintColor;
  final Border? border;

  const GlassmorphicCard({
    super.key,
    required this.child,
    this.blur = 16,
    this.opacity = 0.18,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.padding,
    this.tintColor,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          decoration: BoxDecoration(
            color: (tintColor ?? Colors.white).withValues(alpha: opacity),
            borderRadius: borderRadius,
            border: border ??
                Border.all(
                  color: Colors.white.withValues(alpha: 0.12),
                  width: 0.8,
                ),
          ),
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}
