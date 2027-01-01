import 'package:flutter/material.dart';

import 'app/app_services.dart';
import 'bootstrap_public.dart';
import 'models/group_model.dart';
import 'screens/group_dashboard_screen.dart';
import 'services/group_bootstrap.dart';
import 'services/theme_manager.dart';
import 'services/welcome_store.dart';
import 'widgets/shared/app_appearance_section.dart';
import 'theme/app_theme.dart';
import 'theme/app_theme_tokens.dart';
import 'theme/neutral_theme.dart';

Future<void> main() async {
  await mainPublic();
}

/// Ponto de entrada do app público offline ("Peladex").
Future<void> mainPublic() async {
  await bootstrapPublic();
  await ThemeManager.instance.init(
    defaultSelection: AppThemeSelection.publicDefault,
  );
  runApp(const PeladaRaizApp());
}

/// Aplicativo raiz do flavor público offline ("Peladex").
class PeladaRaizApp extends StatelessWidget {
  const PeladaRaizApp({super.key});

  /// Rota raiz usada para recarregar o app após importação de backup `.db`.
  static const String rootRoute = '/';

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeSelection>(
      valueListenable: ThemeManager.instance.listenable,
      builder: (context, selection, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: NeutralTheme.appName,
          theme: AppTheme.build(selection),
          initialRoute: rootRoute,
          routes: <String, WidgetBuilder>{
            rootRoute: (_) => const PublicEntryGate(),
          },
        );
      },
    );
  }
}

/// Decide o fluxo inicial do app público sem login:
/// - Se já existir um grupo local, abre direto o [GroupDashboardScreen].
/// - Se for o primeiro uso (sem grupo), mostra o cadastro inicial de grupo e dono.
class PublicEntryGate extends StatefulWidget {
  const PublicEntryGate({super.key});

  @override
  State<PublicEntryGate> createState() => _PublicEntryGateState();
}

class _PublicEntryGateState extends State<PublicEntryGate> {
  bool _isLoading = true;
  String? _loadError;
  GroupModel? _activeGroup;

  @override
  void initState() {
    super.initState();
    _loadInitialGroup();
  }

  Future<void> _loadInitialGroup() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final groups = await AppServices.instance.groups.getMyGroups();
      if (!mounted) return;
      setState(() {
        _activeGroup = groups.isNotEmpty ? groups.first : null;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Não foi possível abrir os dados locais: $e';
        _isLoading = false;
      });
    }
  }

  void _onGroupCreated(GroupModel group) {
    if (!mounted) return;
    setState(() {
      _activeGroup = group;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: NeutralColors.danger,
                  size: 48,
                ),
                const SizedBox(height: 16),
                Text(
                  _loadError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: NeutralColors.textPrimary),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _loadInitialGroup,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final group = _activeGroup;
    if (group != null) {
      return GroupDashboardScreen(
        groupId: group.id,
        groupName: group.name,
      );
    }

    return PublicWelcomeScreen(onGroupCreated: _onGroupCreated);
  }
}

/// Tela de boas-vindas do primeiro uso do app público offline.
/// Pede o nome do grupo e o nome do dono para criar o grupo local.
class PublicWelcomeScreen extends StatefulWidget {
  const PublicWelcomeScreen({
    super.key,
    required this.onGroupCreated,
  });

  final ValueChanged<GroupModel> onGroupCreated;

  @override
  State<PublicWelcomeScreen> createState() => _PublicWelcomeScreenState();
}

class _PublicWelcomeScreenState extends State<PublicWelcomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _groupNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _groupNameController.dispose();
    _ownerNameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);

    try {
      final created = await AppServices.instance.groups.createGroup(
        name: _groupNameController.text.trim(),
        adminPlayerName: _ownerNameController.text.trim(),
      );

      try {
        await GroupBootstrap.instance.prefetch(created.id, force: true);
      } catch (_) {
        // Não bloqueia a entrada no grupo se o aquecimento de snapshot falhar.
      }

      if (!mounted) return;
      widget.onGroupCreated(created);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao criar grupo: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.sports_soccer,
                      size: 64,
                      color: NeutralColors.primary,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      NeutralTheme.appName,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: NeutralColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Configure sua pelada para começar. Todos os dados ficam salvos neste aparelho.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: NeutralColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 32),
                    TextFormField(
                      key: const Key('public_welcome_group_name'),
                      controller: _groupNameController,
                      enabled: !_isSubmitting,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Nome do grupo',
                        hintText: 'Ex.: Pelada de Quinta',
                        prefixIcon: Icon(Icons.groups),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Informe o nome do grupo';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('public_welcome_owner_name'),
                      controller: _ownerNameController,
                      enabled: !_isSubmitting,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: const InputDecoration(
                        labelText: 'Seu nome (dono do grupo)',
                        hintText: 'Ex.: Carlos',
                        prefixIcon: Icon(Icons.person),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Informe o nome do dono';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    const AppAppearanceSection(),
                    const SizedBox(height: 24),
                    FilledButton(
                      key: const Key('public_welcome_submit'),
                      onPressed: _isSubmitting ? null : _submit,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: NeutralColors.onPrimary,
                              ),
                            )
                          : const Text(
                              'Criar grupo e começar',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
