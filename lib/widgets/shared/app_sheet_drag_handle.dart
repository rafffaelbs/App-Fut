import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';

/// Alça superior padrão (`36×4dp`) para bottom sheets (COM-06).
class AppSheetDragHandle extends StatelessWidget {
  final EdgeInsetsGeometry margin;

  const AppSheetDragHandle({
    super.key,
    this.margin = const EdgeInsets.only(top: 10, bottom: 12),
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Center(
      child: Container(
        width: 36,
        height: 4,
        margin: margin,
        decoration: BoxDecoration(
          color: tokens.textMuted.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(
            tokens.style == AppStyle.varzea || tokens.style == AppStyle.jornal
                ? 0
                : 2,
          ),
        ),
      ),
    );
  }
}
