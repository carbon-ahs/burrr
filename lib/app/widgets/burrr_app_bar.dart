import 'package:burrr/core/constants/app_strings.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_dimensions.dart';
import '../../core/constants/app_icon_size.dart';
import 'burrr_app_logo.dart';

class BurrrAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BurrrAppBar({
    super.key,
    this.size = AppIconSize.appbarLogo,
    this.title = AppStrings.appName,
    this.actions,
    this.bottom,
  });

  final double size;
  final String title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return AppBar(
      backgroundColor: colorScheme.secondaryContainer,
      foregroundColor: colorScheme.onSecondaryContainer,
      leading: Padding(
        padding: const EdgeInsets.all(AppDimensions.spacingLG),
        child: BurrrAppLogo(color: colorScheme.onSecondaryContainer),
      ),
      title: Text(
        title,
        style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
      ),
      actions: actions,
      bottom: bottom,
    );
  }
}
