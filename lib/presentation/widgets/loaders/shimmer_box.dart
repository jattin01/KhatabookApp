import 'package:hisabwalla/app/themes/app_dimensions.dart';
import 'package:hisabwalla/app/themes/app_palette.dart';
import 'package:hisabwalla/core/utils/extensions/context_extension.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Shared shimmer placeholder box.
class ShimmerBox extends StatelessWidget {
  /// Creates a shimmer box.
  const ShimmerBox({
    required this.height,
    this.width = double.infinity,
    this.radius = AppDimensions.radiusLG,
    super.key,
  });

  /// Placeholder height.
  final double height;

  /// Placeholder width.
  final double width;

  /// Border radius.
  final double radius;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Shimmer.fromColors(
      baseColor: palette.shimmerBase,
      highlightColor: palette.shimmerHighlight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.shimmerBase,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: SizedBox(width: width, height: height),
      ),
    );
  }
}
