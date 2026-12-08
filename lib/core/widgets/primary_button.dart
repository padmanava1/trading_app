import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';

/// Full-width filled button with a loading state. Passing `onPressed: null`
/// disables it.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: color == null
          ? null
          : FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: AppColors.onAccent,
            ),
      child: AnimatedSwitcher(
        duration: AppDurations.short,
        child: isLoading
            ? const SizedBox.square(
                key: ValueKey('loading'),
                dimension: AppSizes.iconMd,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(label, key: ValueKey(label)),
      ),
    );
  }
}
