import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

/// Two concentric circular borders around a centered icon/image.
/// Sizes itself from available width (always bounded, even inside
/// a scroll view), so it never needs a bounded height from its parent.
class ConcentricIconBadge extends StatelessWidget {
  final String assetPath;
  final double borderWidth;
  final double gapBetweenBorders;
  final double iconSizeFactor; // fraction of the inner circle's diameter
  final double widthFactor; // fraction of available width used as diameter

  const ConcentricIconBadge({
    super.key,
    required this.assetPath,
    this.borderWidth = 4,
    this.gapBetweenBorders = 18,
    this.iconSizeFactor = 0.55,
    this.widthFactor = 0.9,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1, // guarantees a perfect square -> perfect circle
      child: FractionallySizedBox(
        widthFactor: widthFactor,
        heightFactor: widthFactor, // same factor on both axes, since box is square
        child: _CircleBorder(
          borderWidth: borderWidth,
          child: Padding(
            padding: EdgeInsets.all(gapBetweenBorders),
            child: _CircleBorder(
              borderWidth: borderWidth,
              child: Center(
                child: LayoutBuilder(
                  builder: (context, inner) => Image.asset(
                    assetPath,
                    width: inner.biggest.shortestSide * iconSizeFactor,
                    height: inner.biggest.shortestSide * iconSizeFactor,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleBorder extends StatelessWidget {
  final double borderWidth;
  final Widget child;

  const _CircleBorder({required this.borderWidth, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.black, width: borderWidth),
      ),
      child: child,
    );
  }
}