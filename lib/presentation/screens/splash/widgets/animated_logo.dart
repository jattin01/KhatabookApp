import 'package:hisabwalla/app/themes/app_dimensions.dart';
import 'package:flutter/material.dart';

/// Animated logo used on the splash screen.
class AnimatedLogo extends StatelessWidget {
  /// Creates an animated logo widget.
  const AnimatedLogo({
    required this.animation,
    super.key,
  });

  /// Brand wordmark (mascot + name).
  static const String asset = 'assets/icons/app_logo.png';

  /// Shared animation for fade and scale.
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: animation,
          // Full wordmark (mascot + name), sized by width.
          child: Image.asset(
            asset,
            width: AppDimensions.splashLogoWidth,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
