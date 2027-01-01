import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app_do_fut/app/app_services.dart';
import '../models/voting_models.dart';
import '../theme/app_theme_tokens.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_page_header.dart';
import '../widgets/shared/app_state_views.dart';

/// Tela de votação de notas da comunidade (app e site).
/// Um jogador por vez, 6 notas de 0 a 100, observação opcional até 500 letras,
/// Pular, salvar a cada jogador, continuar depois e alterar até fechar.
class VoteScreen extends StatefulWidget {
  final String groupId;
  final VoteState? initialState;

  const VoteScreen({
    super.key,
    required this.groupId,
    this.initialState,
  });

  @override
  State<VoteScreen> createState() => _VoteScreenState();
}

class _VoteScreenState extends State<VoteScreen> {
  static const _attrKeys = ['pac', 'sho', 'pas', 'dri', 'def', 'phy'];
  static const _attrLabels = {
    'pac': 'RIT (Ritmo)',
    'sho': 'FIN (Finalização)',
    'pas': 'PAS (Passe)',
    'dri': 'DRI (Drible)',
    'def': 'DEF (Defesa)',
    'phy': 'FIS (Físico)',
  };

  bool _loading = true;
  String? _loadError;
  VoteState? _state;
  late Map<String, PlayerVote> _votesByTarget;
  int _currentIndex = 0;
  bool _saving = false;

  late final Map<String, TextEditingController> _scoreControllers;
  final TextEditingController _obsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _votesByTarget = {};
    _scoreControllers = {
      for (final k in _attrKeys) k: TextEditingController(),
    };
    if (widget.initialState != null) {
      _applyState(widget.initialState!);
    } else {
      _load();
    }
  }

  @override
  void dispose() {
    for (final c in _scoreControllers.values) {
      c.dispose();
    }
    _obsController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repo = AppServices.instance.voting;
    if (repo == null) {
      setState(() {
        _loading = false;
        _loadError = 'Votação indisponível neste app.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final state = await repo.getVoteState(widget.groupId);
      if (!mounted) return;
      _applyState(state);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Não foi possível carregar a votação. Verifique sua internet.';
      });
    }
  }

  void _applyState(VoteState state) {
    _state = state;
    _votesByTarget = {for (final v in state.myVotes) v.targetId: v};

    // Começa no primeiro jogador ainda não votado (ou no índice 0 se já votou em todos)
    var startIndex = 0;
    for (var i = 0; i < state.targets.length; i++) {
      if (!_votesByTarget.containsKey(state.targets[i].id)) {
        startIndex = i;
        break;
      }
    }
    _currentIndex = state.targets.isEmpty ? 0 : startIndex;
    _loading = false;
    _loadFieldsForCurrent();
    if (mounted) setState(() {});
  }

  VoteTarget? get _currentTarget {
    final targets = _state?.targets ?? const [];
    if (targets.isEmpty || _currentIndex < 0 || _currentIndex >= targets.length) {
      return null;
    }
    return targets[_currentIndex];
  }

  void _loadFieldsForCurrent() {
    final target = _currentTarget;
    if (target == null) return;
    final existing = _votesByTarget[target.id];
    if (existing != null) {
      _scoreControllers['pac']!.text = existing.pac.toString();
      _scoreControllers['sho']!.text = existing.sho.toString();
      _scoreControllers['pas']!.text = existing.pas.toString();
      _scoreControllers['dri']!.text = existing.dri.toString();
      _scoreControllers['def']!.text = existing.def.toString();
      _scoreControllers['phy']!.text = existing.phy.toString();
      _obsController.text = existing.obs;
    } else {
      for (final c in _scoreControllers.values) {
        c.clear();
      }
      _obsController.clear();
    }
  }

  void _goToIndex(int index) {
    final targets = _state?.targets ?? const [];
    if (targets.isEmpty) return;
    setState(() {
      _currentIndex = index.clamp(0, targets.length - 1);
      _loadFieldsForCurrent();
    });
  }

  void _goNext() {
    final targets = _state?.targets ?? const [];
    if (targets.isEmpty) return;
    // Tenta avançar para o próximo índice; se chegou ao fim, volta ao 0
    final next = (_currentIndex + 1) % targets.length;
    _goToIndex(next);
  }

  Map<String, int>? _parseScores() {
    final parsed = <String, int>{};
    for (final key in _attrKeys) {
      final raw = _scoreControllers[key]!.text.trim();
      final val = int.tryParse(raw);
      if (val == null || val < 0 || val > 100) {
        return null;
      }
      parsed[key] = val;
    }
    return parsed;
  }

  Future<void> _saveCurrent() async {
    final repo = AppServices.instance.voting;
    final period = _state?.period;
    final target = _currentTarget;
    if (repo == null || period == null || target == null || _saving) return;

    final scores = _parseScores();
    if (scores == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preencha todas as 6 notas com valores entre 0 e 100.'),
        ),
      );
      return;
    }

    final obs = _obsController.text.trim();
    if (obs.length > 500) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A observação pode ter no máximo 500 letras.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await repo.castVote(
        periodId: period.id,
        targetPlayerId: target.id,
        pac: scores['pac']!,
        sho: scores['sho']!,
        pas: scores['pas']!,
        dri: scores['dri']!,
        def: scores['def']!,
        phy: scores['phy']!,
        obs: obs,
      );
      if (!mounted) return;
      setState(() {
        _votesByTarget[target.id] = PlayerVote(
          targetId: target.id,
          pac: scores['pac']!,
          sho: scores['sho']!,
          pas: scores['pas']!,
          dri: scores['dri']!,
          def: scores['def']!,
          phy: scores['phy']!,
          obs: obs,
        );
        _saving = false;
      });

      final total = _state!.targets.length;
      if (_votesByTarget.length >= total) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Voto salvo! Você já avaliou todos os jogadores.'),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Voto salvo para ${target.name}.'),
            duration: const Duration(seconds: 1),
          ),
        );
        _goNext();
      }
    } catch (_) {
      // Sem internet ou erro no servidor: avisa sem apagar o que foi digitado
      if (!mounted) return;
      final tokens = context.appTokens;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Não foi possível salvar agora. Verifique sua internet — suas notas continuam na tela.',
          ),
          backgroundColor: tokens.error,
        ),
      );
    }
  }

  Future<void> _removeCurrentVote() async {
    final repo = AppServices.instance.voting;
    final period = _state?.period;
    final target = _currentTarget;
    if (repo == null || period == null || target == null || _saving) return;

    setState(() => _saving = true);
    try {
      await repo.removeVote(periodId: period.id, targetPlayerId: target.id);
      if (!mounted) return;
      setState(() {
        _votesByTarget.remove(target.id);
        _saving = false;
        _loadFieldsForCurrent();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Voto removido para ${target.name}.')),
      );
    } catch (_) {
      if (!mounted) return;
      final tokens = context.appTokens;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Não foi possível remover o voto agora. Verifique sua internet.',
          ),
          backgroundColor: tokens.error,
        ),
      );
    }
  }

  void _openPlayerPicker() {
    final targets = _state?.targets ?? const [];
    if (targets.isEmpty) return;
    final tokens = context.appTokens;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: tokens.surface,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, controller) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Escolher jogador (${_votesByTarget.length} de ${targets.length})',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: tokens.textMuted),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: tokens.border),
              Expanded(
                child: ListView.builder(
                  controller: controller,
                  itemCount: targets.length,
                  itemBuilder: (_, i) {
                    final t = targets[i];
                    final voted = _votesByTarget.containsKey(t.id);
                    final isCurrent = i == _currentIndex;
                    return ListTile(
                      selected: isCurrent,
                      leading: Icon(
                        voted
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked,
                        color: voted ? tokens.success : tokens.textMuted,
                      ),
                      title: Text(
                        t.name,
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontWeight:
                              isCurrent ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      trailing: Text(
                        voted ? 'Votado' : 'Pendente',
                        style: TextStyle(
                          fontSize: 12,
                          color: voted ? tokens.success : tokens.textMuted,
                        ),
                      ),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _goToIndex(i);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final state = _state;
    final period = state?.period;
    final targets = state?.targets ?? const [];
    final target = _currentTarget;

    return Scaffold(
      backgroundColor: tokens.bg,
      body: Container(
        decoration: tokens.bgGradient != null
            ? BoxDecoration(gradient: tokens.bgGradient)
            : null,
        child: SafeArea(
          child: Column(
            children: [
              AppPageHeader(
                title: period?.title.isNotEmpty == true
                    ? period!.title
                    : 'Votar',
                subtitle: targets.isNotEmpty
                    ? '${_votesByTarget.length} de ${targets.length} votados'
                    : null,
                leading: IconButton(
                  icon: Icon(Icons.arrow_back, color: tokens.headerText),
                  onPressed: () => Navigator.of(context).pop(true),
                ),
                actions: [
                  if (targets.isNotEmpty)
                    IconButton(
                      icon: Icon(Icons.list_rounded, color: tokens.headerText),
                      tooltip: 'Lista de jogadores',
                      onPressed: _openPlayerPicker,
                    ),
                ],
              ),
              Expanded(
                child: _loading
                    ? const AppLoadingState()
                    : _loadError != null
                        ? AppErrorState(
                            message: _loadError!,
                            onRetry: _load,
                          )
                        : (period == null || !period.open || !state!.canVote)
                            ? const AppEmptyState(
                                icon: Icons.how_to_vote_outlined,
                                title: 'Votação indisponível',
                                subtitle:
                                    'Não há votação aberta para a sua conta neste momento.',
                              )
                            : target == null
                                ? const AppEmptyState(
                                    icon: Icons.people_outline_rounded,
                                    title: 'Nenhum jogador para avaliar',
                                  )
                                : _buildVoteBody(tokens, target, targets.length),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVoteBody(
    AppThemeTokens tokens,
    VoteTarget target,
    int totalTargets,
  ) {
    final alreadyVoted = _votesByTarget.containsKey(target.id);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Barra de progresso + contador ("12 de 40")
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Jogador ${_currentIndex + 1} de $totalTargets',
                      style: tokens.numberStyle(
                        fontSize: 14,
                        color: tokens.textMuted,
                      ),
                    ),
                  ),
                  Text(
                    '${_votesByTarget.length} de $totalTargets',
                    key: const Key('vote_counter_text'),
                    style: tokens.numberStyle(
                      fontSize: 14,
                      color: tokens.accentText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(tokens.chipRadius),
                child: LinearProgressIndicator(
                  value: totalTargets == 0
                      ? 0
                      : _votesByTarget.length / totalTargets,
                  minHeight: 6,
                  color: tokens.accent,
                  backgroundColor: tokens.surfaceAlt,
                ),
              ),
              const SizedBox(height: 14),

              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: tokens.accentSoft,
                          child: Icon(
                            Icons.person_rounded,
                            color: tokens.accentText,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                target.name,
                                key: const Key('vote_target_name'),
                                style: TextStyle(
                                  fontFamily: tokens.bodyFontFamily,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              Text(
                                alreadyVoted
                                    ? 'Voto salvo (você pode alterar)'
                                    : 'Dê as 6 notas de 0 a 100',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: alreadyVoted
                                      ? tokens.success
                                      : tokens.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Grade 2x3 das 6 notas
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 2.35,
                      children: [
                        for (final key in _attrKeys)
                          TextField(
                            key: Key('vote_field_$key'),
                            controller: _scoreControllers[key],
                            enabled: !_saving,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(3),
                            ],
                            style: tokens.numberStyle(
                              fontSize: 18,
                              color: tokens.textPrimary,
                            ),
                            decoration: InputDecoration(
                              labelText: _attrLabels[key],
                              hintText: '0–100',
                              labelStyle: TextStyle(
                                color: tokens.textMuted,
                                fontSize: 12,
                              ),
                              filled: true,
                              fillColor: tokens.surfaceAlt,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(tokens.controlRadius),
                                borderSide: BorderSide(
                                  color: tokens.border,
                                  width: tokens.borderWidth,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Observação opcional (até 500 letras)
                    TextField(
                      key: const Key('vote_field_obs'),
                      controller: _obsController,
                      enabled: !_saving,
                      maxLength: 500,
                      maxLines: 3,
                      minLines: 2,
                      style: TextStyle(color: tokens.textPrimary, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: 'Observação (opcional)',
                        hintText: 'Algum comentário sobre o jogador...',
                        labelStyle: TextStyle(
                          color: tokens.textMuted,
                          fontSize: 13,
                        ),
                        filled: true,
                        fillColor: tokens.surfaceAlt,
                        border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(tokens.controlRadius),
                          borderSide: BorderSide(
                            color: tokens.border,
                            width: tokens.borderWidth,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        key: const Key('vote_save_button'),
                        onPressed: _saving ? null : _saveCurrent,
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.accent,
                          foregroundColor: tokens.onAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(tokens.controlRadius),
                          ),
                        ),
                        child: _saving
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: tokens.onAccent,
                                ),
                              )
                            : Text(
                                alreadyVoted
                                    ? 'Atualizar voto'
                                    : 'Salvar e próximo',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            key: const Key('vote_skip_button'),
                            onPressed: _saving ? null : _goNext,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: tokens.textPrimary,
                              side: BorderSide(color: tokens.border),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(tokens.controlRadius),
                              ),
                            ),
                            child: const Text('Pular'),
                          ),
                        ),
                        if (alreadyVoted) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              key: const Key('vote_remove_button'),
                              onPressed: _saving ? null : _removeCurrentVote,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: tokens.error,
                                side: BorderSide(
                                  color: tokens.error.withValues(alpha: 0.5),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    tokens.controlRadius,
                                  ),
                                ),
                              ),
                              child: const Text('Apagar voto'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
