import 'package:burrr/core/constants/app_icon_size.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

import '../../core/constants/app_assets.dart';

/// Renders the Burrr dental logo tinted to the current theme.
class BurrrAppLogo extends StatelessWidget {
  const BurrrAppLogo({
    super.key,
    this.size = AppIconSize.appbarLogo,
    this.color,
  });

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return RotatedBox(
      quarterTurns: 1,
      child: SvgPicture.asset(
        AppAssets.appLogoSvg,
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(
          color ?? Theme.of(context).colorScheme.onSurface,
          BlendMode.srcIn,
        ),
      ),
    );
  }
}
