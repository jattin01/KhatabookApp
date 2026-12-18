import 'package:hisabwalla/app/themes/app_dimensions.dart';
import 'package:hisabwalla/core/utils/extensions/context_extension.dart';
import 'package:hisabwalla/core/constants/app_constants.dart';
import 'package:hisabwalla/presentation/widgets/buttons/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Shared branded error view.
class BrandedErrorView extends StatelessWidget {
  /// Creates an error view.
  const BrandedErrorView({
    required this.message,
    required this.onRetry,
    super.key,
  });

  /// Message shown to the user.
  final String message;

  /// Retry callback.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.pagePadding),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SvgPicture.asset(
              AppConstants.errorStateAsset,
              height: 160,
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            Text(
              'Something went wrong',
              style: context.textStyles.title,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Text(
              message,
              style: context.textStyles.bodyMuted,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.spaceXL),
            PrimaryButton(label: 'Try Again', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
