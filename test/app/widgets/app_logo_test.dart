import 'package:burrr/app/widgets/app_logo.dart';
import 'package:burrr/core/constants/app_assets.dart';
import 'package:burrr/core/constants/app_icon_size.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(BurrAppLogo, () {
    testWidgets('renders the bundled logo at the default size', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: BurrAppLogo())),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      final provider = image.image as AssetImage;
      expect(provider.assetName, AppAssets.appLogo);
      expect(image.width, AppIconSize.appLogo);
      expect(image.height, AppIconSize.appLogo);
      expect(image.semanticLabel, AppStrings.appName);
    });
  });
}
