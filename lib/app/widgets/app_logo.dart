import 'package:burrr/core/constants/app_assets.dart';
import 'package:burrr/core/constants/app_icon_size.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:flutter/material.dart';

/// Renders the Burrr dental logo tinted to the current theme.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = AppIconSize.appLogo});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      AppAssets.appLogo,
      width: size,
      height: size,
      fit: BoxFit.contain,
      color: Theme.of(context).colorScheme.onSurface,
      semanticLabel: AppStrings.appName,
    );
  }
}
