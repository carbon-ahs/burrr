import 'package:burrr/core/constants/app_animation.dart';
import 'package:burrr/core/constants/app_assets.dart';
import 'package:burrr/core/constants/app_icon_size.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Shows the Burrr logo spinning continuously, for loading states.
class RotatingLogo extends StatefulWidget {
  const RotatingLogo({
    super.key,
    this.size = AppIconSize.loadingLogo,
    this.duration = AppAnimation.logoSpinDuration,
    this.color,
  });

  /// Width and height of the square logo.
  final double size;

  /// Time taken for one full clockwise rotation.
  final Duration duration;

  /// Tint applied to the logo. Defaults to the theme's `onSurface` colour.
  final Color? color;

  @override
  State<RotatingLogo> createState() => _RotatingLogoState();
}

class _RotatingLogoState extends State<RotatingLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: widget.duration, vsync: this)
      ..repeat();
  }

  @override
  void didUpdateWidget(covariant RotatingLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration == oldWidget.duration) {
      return;
    }
    _controller.duration = widget.duration;
    if (_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.onSurface;
    return RotationTransition(
      turns: _controller,
      child: SvgPicture.asset(
        AppAssets.appLogoSvg,
        width: widget.size,
        height: widget.size,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        semanticsLabel: AppStrings.appName,
      ),
    );
  }
}
