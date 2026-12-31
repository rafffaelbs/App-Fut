import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';

class TeamLogo extends StatelessWidget {
  final String label;
  final String assetPath;
  final double size;

  const TeamLogo({
    super.key,
    required this.label,
    required this.assetPath,
    this.size = 50,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Column(
      children: [
        Image.asset(
          assetPath,
          width: size,
          height: size,
          opacity: const AlwaysStoppedAnimation(0.7),
          errorBuilder: (context, error, stackTrace) {
            return Icon(Icons.checkroom, color: tokens.textMuted, size: size * 0.8);
          },
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: tokens.textPrimary.withValues(alpha: 0.9),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}