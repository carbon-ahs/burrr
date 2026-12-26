import 'package:burrr/app/widgets/rotating_logo.dart';
import 'package:burrr/core/constants/app_assets.dart';
import 'package:burrr/core/constants/app_icon_size.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(RotatingLogo, () {
    testWidgets('renders the bundled SVG logo at the default size', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: RotatingLogo())),
        ),
      );

      final svg = tester.widget<SvgPicture>(find.byType(SvgPicture));
      final loader = svg.bytesLoader as SvgAssetLoader;
      final context = tester.element(find.byType(RotatingLogo));
      final expectedColor = Theme.of(context).colorScheme.onSurface;

      expect(loader.assetName, AppAssets.appLogoSvg);
      expect(svg.width, AppIconSize.loadingLogo);
      expect(svg.height, AppIconSize.loadingLogo);
      expect(svg.semanticsLabel, AppStrings.appName);
      expect(svg.colorFilter, ColorFilter.mode(expectedColor, BlendMode.srcIn));
      expect(tester.takeException(), isNull);
    });

    testWidgets('keeps rotating clockwise over time', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: RotatingLogo())),
        ),
      );
      final turnsFinder = find.descendant(
        of: find.byType(RotatingLogo),
        matching: find.byType(RotationTransition),
      );
      double turnsValue() =>
          tester.widget<RotationTransition>(turnsFinder).turns.value;

      expect(turnsValue(), 0.0);

      await tester.pump(const Duration(milliseconds: 300));
      expect(turnsValue(), closeTo(0.25, 0.001));

      await tester.pump(const Duration(milliseconds: 300));
      expect(turnsValue(), closeTo(0.5, 0.001));
    });

    testWidgets('uses a custom size, colour, and rotation duration', (
      tester,
    ) async {
      const spinDuration = Duration(seconds: 2);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: RotatingLogo(
                size: 64,
                duration: spinDuration,
                color: Colors.teal,
              ),
            ),
          ),
        ),
      );

      final svg = tester.widget<SvgPicture>(find.byType(SvgPicture));
      final turnsFinder = find.descendant(
        of: find.byType(RotatingLogo),
        matching: find.byType(RotationTransition),
      );

      expect(svg.width, 64);
      expect(svg.height, 64);
      expect(
        svg.colorFilter,
        const ColorFilter.mode(Colors.teal, BlendMode.srcIn),
      );

      await tester.pump(const Duration(milliseconds: 500));
      expect(
        tester.widget<RotationTransition>(turnsFinder).turns.value,
        closeTo(0.25, 0.001),
      );
    });
  });
}
