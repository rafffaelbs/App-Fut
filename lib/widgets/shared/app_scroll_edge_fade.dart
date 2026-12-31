import 'package:flutter/material.dart';

/// Aplica um fade sutil na borda direita de fileiras horizontais roláveis
/// (chips de filtro, abas, etc.) para indicar visualmente que há mais conteúdo
/// ao rolar (COM-03).
///
/// Usa `ShaderMask` com `BlendMode.dstIn`, funcionando sobre qualquer fundo
/// (sólido, degradê ou modo claro/escuro).
class AppScrollEdgeFade extends StatelessWidget {
  final Widget child;
  final double fadeWidth;
  final bool enabled;

  const AppScrollEdgeFade({
    super.key,
    required this.child,
    this.fadeWidth = 24,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled || fadeWidth <= 0) return child;

    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (Rect bounds) {
        if (bounds.width <= fadeWidth) {
          return const LinearGradient(
            colors: [Colors.black, Colors.black],
          ).createShader(bounds);
        }
        final stop = ((bounds.width - fadeWidth) / bounds.width).clamp(0.0, 1.0);
        return LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: [0.0, stop, 1.0],
          colors: const [Colors.black, Colors.black, Colors.transparent],
        ).createShader(bounds);
      },
      child: child,
    );
  }
}
