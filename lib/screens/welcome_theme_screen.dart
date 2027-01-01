import 'package:flutter/material.dart';

import '../services/welcome_store.dart';
import '../widgets/shared/app_appearance_section.dart';

/// Tela de boas-vindas no primeiro uso com escolha de tema (SH4).
///
/// Reaproveita [AppAppearanceSection] e permite pular ou continuar.
class WelcomeThemeScreen extends StatelessWidget {
  const WelcomeThemeScreen({super.key, required this.onContinue});

  final VoidCallback onContinue;

  Future<void> _finish() async {
    await WelcomeStore.markSeen();
    onContinue();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Boas-vindas'),
        actions: [
          TextButton(
            onPressed: _finish,
            child: const Text('Pular'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Escolha o visual do app',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Você pode mudar o estilo, a cor e o modo claro/escuro a qualquer momento.',
            ),
            const SizedBox(height: 16),
            const AppAppearanceSection(),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _finish,
                child: const Text('Continuar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
