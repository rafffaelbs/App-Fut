import 'dart:async';
import 'package:flutter/material.dart';
import 'package:app_do_fut/app/app_services.dart';
import '../../models/voting_models.dart';
import '../../screens/vote_screen.dart';
import '../../theme/app_theme_tokens.dart';
import 'app_card.dart';

/// Cartão de entrada para a votação na tela inicial (app e site).
/// Só aparece enquanto há período aberto e a pessoa pode votar (`canVote`).
class VoteEntryCard extends StatefulWidget {
  final String groupId;

  const VoteEntryCard({super.key, required this.groupId});

  @override
  State<VoteEntryCard> createState() => _VoteEntryCardState();
}

class _VoteEntryCardState extends State<VoteEntryCard> {
  VoteState? _state;
  StreamSubscription<bool>? _authSub;

  @override
  void initState() {
    super.initState();
    _load();
    _authSub = AppServices.instance.auth.signedInChanges.listen(
      (_) {
        _load();
      },
      onError: (Object _, StackTrace _) {},
    );
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant VoteEntryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.groupId != widget.groupId) {
      _load();
    }
  }

  Future<void> _load() async {
    final repo = AppServices.instance.voting;
    final auth = AppServices.instance.auth;
    if (repo == null || !auth.isSignedIn) {
      if (mounted && _state != null) setState(() => _state = null);
      return;
    }
    try {
      final state = await repo.getVoteState(widget.groupId);
      if (mounted) {
        setState(() => _state = state);
      }
    } catch (_) {
      // Sem internet, sem período ou não-membro: fica escondido sem quebrar a tela
      if (mounted && _state != null) setState(() => _state = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = _state;
    final period = state?.period;
    if (state == null || period == null || !period.open || !state.canVote) {
      return const SizedBox.shrink();
    }

    final tokens = context.appTokens;
    final total = state.targets.length;
    final voted = state.myVotes.length;

    return AppCard(
      key: const Key('vote_entry_card'),
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => VoteScreen(
              groupId: widget.groupId,
              initialState: state,
            ),
          ),
        );
        _load();
      },
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tokens.accentSoft,
              borderRadius: BorderRadius.circular(tokens.controlRadius),
              border: Border.all(
                color: tokens.border,
                width: tokens.borderWidth,
              ),
            ),
            child: Icon(
              Icons.how_to_vote_rounded,
              color: tokens.accentText,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  period.title.isNotEmpty ? period.title : 'Votação aberta',
                  style: TextStyle(
                    fontFamily: tokens.bodyFontFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  total > 0
                      ? '$voted de $total jogadores votados · Toque para votar'
                      : 'Toque para avaliar os jogadores',
                  style: TextStyle(
                    fontFamily: tokens.bodyFontFamily,
                    fontSize: 12,
                    color: tokens.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: tokens.accentText),
        ],
      ),
    );
  }
}
