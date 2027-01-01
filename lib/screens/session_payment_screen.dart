import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/app_services.dart';
import '../models/player_model.dart';
import '../models/session_model.dart';
import '../models/session_payment_model.dart';
import '../services/pix_receiver_defaults_store.dart';
import '../services/session_confirmed_store.dart';
import '../theme/app_theme_tokens.dart';
import '../utils/pix_brcode_generator.dart';
import '../utils/player_identity.dart';
import '../utils/session_payment_calculator.dart';
import '../utils/whatsapp_list_parser.dart';
import '../widgets/shared/app_card.dart';

/// Tela de controle de pagamento da pelada com Pix Copia e Cola (Bloco 5, Item 5).
///
/// - App pessoal: visível apenas para admin; dados ficam só no celular (`SharedPreferences`).
/// - Peladex: dono é admin; dados ficam no banco local (`session_payments`) e entram no backup.
/// - Site (`web_readonly`): não acessível (`isReadOnly == true` e `sessionPayments == null`).
class SessionPaymentScreen extends StatefulWidget {
  final String groupId;
  final SessionModel session;

  const SessionPaymentScreen({
    super.key,
    required this.groupId,
    required this.session,
  });

  @override
  State<SessionPaymentScreen> createState() => _SessionPaymentScreenState();
}

class _SessionPaymentScreenState extends State<SessionPaymentScreen> {
  final _amountController = TextEditingController();
  final _pixKeyController = TextEditingController();
  final _receiverNameController = TextEditingController();
  final _receiverCityController = TextEditingController();

  bool _isLoading = true;
  bool _pixExpanded = false;
  PixKeyType _pixKeyType = PixKeyType.auto;
  late SessionPaymentData _data;
  List<PlayerModel> _groupPlayers = const [];

  @override
  void initState() {
    super.initState();
    _data = SessionPaymentData(
      sessionId: widget.session.id,
      headerTitle: widget.session.title,
    );
    _loadData();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _pixKeyController.dispose();
    _receiverNameController.dispose();
    _receiverCityController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final repo = AppServices.instance.sessionPayments;
    final defaults = await PixReceiverDefaultsStore.load();
    SessionPaymentData? saved;
    if (repo != null) {
      saved = await repo.load(widget.session.id);
    }

    // Carrega elenco do grupo em paralelo para permitir incluir jogadores existentes.
    List<PlayerModel> players = const [];
    try {
      players =
          await AppServices.instance.players.getPlayersByGroup(widget.groupId);
    } catch (_) {
      players = const [];
    }

    SessionPaymentData resolved;
    if (saved != null) {
      resolved = saved.copyWith(
        pixKey: saved.pixKey.isNotEmpty ? saved.pixKey : defaults.pixKey,
        pixKeyType: saved.pixKey.isNotEmpty
            ? saved.pixKeyType
            : defaults.pixKeyType,
        receiverName: saved.receiverName.isNotEmpty
            ? saved.receiverName
            : defaults.receiverName,
        receiverCity: saved.receiverCity.isNotEmpty
            ? saved.receiverCity
            : defaults.receiverCity,
        headerTitle: (saved.headerTitle ?? '').trim().isNotEmpty
            ? saved.headerTitle
            : widget.session.title,
      );
    } else {
      final initialEntries = await _buildInitialEntries(players);
      resolved = SessionPaymentData(
        sessionId: widget.session.id,
        headerTitle: widget.session.title,
        pixKey: defaults.pixKey,
        pixKeyType: defaults.pixKeyType,
        receiverName: defaults.receiverName,
        receiverCity: defaults.receiverCity,
        entries: initialEntries,
      );
    }

    if (!mounted) return;
    _data = resolved;
    _groupPlayers = players;
    _syncControllersFromData();
    _pixExpanded = resolved.pixKey.trim().isEmpty ||
        resolved.receiverName.trim().isEmpty ||
        resolved.receiverCity.trim().isEmpty;
    setState(() => _isLoading = false);
  }

  /// Monta a lista inicial a partir dos confirmados (`SessionConfirmedStore`)
  /// e dos presentes (`present_players_<sessionId>` + `SessionArrivalsRepository`),
  /// sem duplicar por `playerId`.
  Future<List<SessionPaymentEntry>> _buildInitialEntries(
    List<PlayerModel> groupPlayers,
  ) async {
    final seenIds = <String>{};
    final result = <SessionPaymentEntry>[];
    final playerById = {for (final p in groupPlayers) p.id: p};

    void addCandidate(String id, String name) {
      final cleanId = id.trim();
      final cleanName = name.trim();
      if (cleanId.isEmpty && cleanName.isEmpty) return;
      final key = cleanId.isNotEmpty
          ? cleanId
          : 'name:${normalizeWhatsappName(cleanName)}';
      if (!seenIds.add(key)) return;
      result.add(
        SessionPaymentEntry(
          playerId: cleanId.isNotEmpty ? cleanId : key,
          name: cleanName.isNotEmpty
              ? cleanName
              : (playerById[cleanId]?.name ?? 'Jogador'),
        ),
      );
    }

    // 1. Confirmados salvos no celular (Item 3).
    final confirmed = await SessionConfirmedStore.read(widget.session.id);
    for (final p in confirmed) {
      addCandidate(playerIdFromObject(p), (p['name'] ?? '').toString());
    }

    // 2. Presentes locais da partida em andamento (`present_players_<sessionId>`).
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('present_players_${widget.session.id}');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded.whereType<Map>()) {
            final map = Map<String, dynamic>.from(item);
            addCandidate(
              playerIdFromObject(map),
              (map['name'] ?? '').toString(),
            );
          }
        }
      }
    } catch (_) {
      // Ignora JSON inválido.
    }

    // 3. Chegadas persistidas no repositório (`SessionArrivalsRepository`).
    try {
      final arrivals = await AppServices.instance.sessionArrivals
          .getArrivals(widget.session.id);
      for (final a in arrivals) {
        final pid = (a['player_id'] ?? '').toString();
        final name = playerById[pid]?.name ?? (a['name'] ?? '').toString();
        if (pid.isNotEmpty) {
          addCandidate(pid, name);
        }
      }
    } catch (_) {
      // Offline/erro de rede não impede abrir a tela.
    }

    return result;
  }

  void _syncControllersFromData() {
    final cents = _data.mode == PaymentBillingMode.splitTotal
        ? _data.totalCourtCents
        : _data.perPersonCents;
    _amountController.text =
        cents > 0 ? SessionPaymentCalculator.formatCentsBrl(cents) : '';
    _pixKeyController.text = _data.pixKey;
    _pixKeyType = _data.pixKeyType;
    _receiverNameController.text = _data.receiverName;
    _receiverCityController.text = _data.receiverCity;
  }

  Future<void> _updateData(
    SessionPaymentData next, {
    bool savePixDefaults = false,
  }) async {
    setState(() => _data = next);
    final repo = AppServices.instance.sessionPayments;
    if (repo != null) {
      await repo.save(next);
    }
    if (savePixDefaults) {
      await PixReceiverDefaultsStore.save(
        PixReceiverDefaults(
          pixKey: next.pixKey.trim(),
          pixKeyType: next.pixKeyType,
          receiverName: next.receiverName.trim(),
          receiverCity: next.receiverCity.trim(),
        ),
      );
    }
  }

  void _onModeChanged(PaymentBillingMode mode) {
    final next = _data.copyWith(mode: mode);
    _updateData(next);
    final cents = mode == PaymentBillingMode.splitTotal
        ? next.totalCourtCents
        : next.perPersonCents;
    _amountController.text =
        cents > 0 ? SessionPaymentCalculator.formatCentsBrl(cents) : '';
  }

  void _onAmountChanged(String raw) {
    final cents = SessionPaymentCalculator.parseCurrencyToCents(raw) ?? 0;
    if (_data.mode == PaymentBillingMode.splitTotal) {
      _updateData(_data.copyWith(totalCourtCents: cents));
    } else if (_data.mode == PaymentBillingMode.perPerson) {
      _updateData(_data.copyWith(perPersonCents: cents));
    }
  }

  Future<void> _savePixFields() async {
    final next = _data.copyWith(
      pixKey: _pixKeyController.text.trim(),
      pixKeyType: _pixKeyType,
      receiverName: _receiverNameController.text.trim(),
      receiverCity: _receiverCityController.text.trim(),
    );
    await _updateData(next, savePixDefaults: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Dados do Pix salvos para as próximas peladas.')),
    );
  }

  Future<void> _togglePaid(int index) async {
    final current = _data.entries[index];
    if (current.exempt) return;
    final updated = List<SessionPaymentEntry>.from(_data.entries);
    updated[index] = current.copyWith(paid: !current.paid);
    await _updateData(_data.copyWith(entries: updated));
  }

  Future<void> _toggleExemptDialog(int index) async {
    final current = _data.entries[index];
    if (current.exempt) {
      final updated = List<SessionPaymentEntry>.from(_data.entries);
      updated[index] = current.copyWith(
        exempt: false,
        clearExemptReason: true,
      );
      await _updateData(_data.copyWith(entries: updated));
      return;
    }

    final reason = await showDialog<String?>(
      context: context,
      builder: (_) => _ExemptDialog(
        playerName: current.name,
        initialReason: current.exemptReason ?? '',
      ),
    );
    if (reason == null || !mounted) return;

    final updated = List<SessionPaymentEntry>.from(_data.entries);
    updated[index] = current.copyWith(
      exempt: true,
      paid: false,
      exemptReason: reason.isEmpty ? null : reason,
      clearExemptReason: reason.isEmpty,
    );
    await _updateData(_data.copyWith(entries: updated));
  }

  Future<void> _removeEntry(int index) async {
    final updated = List<SessionPaymentEntry>.from(_data.entries)
      ..removeAt(index);
    await _updateData(_data.copyWith(entries: updated));
  }

  Future<void> _showAddPersonDialog() async {
    final existingIds = _data.entries.map((e) => e.playerId).toSet();
    final availablePlayers = _groupPlayers
        .where((p) => !existingIds.contains(p.id))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final selected = await showDialog<SessionPaymentEntry>(
      context: context,
      builder: (_) => _AddPersonDialog(availablePlayers: availablePlayers),
    );

    if (selected == null || !mounted) return;
    final updated = [..._data.entries, selected];
    await _updateData(_data.copyWith(entries: updated));
  }

  Future<void> _showPastePaymentDialog() async {
    final confirmed = await showDialog<PaymentPastePreview>(
      context: context,
      builder: (_) => const _PastePaymentDialog(),
    );

    if (confirmed == null || !mounted) return;
    await _applyPastePreview(confirmed);
  }

  Future<void> _applyPastePreview(PaymentPastePreview preview) async {
    final updatedEntries = List<SessionPaymentEntry>.from(_data.entries);
    final indexByNormName = <String, int>{};
    for (var i = 0; i < updatedEntries.length; i++) {
      indexByNormName[normalizeWhatsappName(updatedEntries[i].name)] = i;
    }

    var markedPaid = 0;
    for (final item in preview.entries) {
      if (item.isSubstitute) continue;
      final norm = item.normalizedName;
      final existingIndex = indexByNormName[norm];
      if (existingIndex != null) {
        if (item.hasCheckmark && !updatedEntries[existingIndex].exempt) {
          updatedEntries[existingIndex] =
              updatedEntries[existingIndex].copyWith(paid: true);
          markedPaid++;
        }
      } else {
        final newEntry = SessionPaymentEntry(
          playerId: 'paste:${DateTime.now().microsecondsSinceEpoch}:$norm',
          name: item.name,
          paid: item.hasCheckmark,
        );
        indexByNormName[norm] = updatedEntries.length;
        updatedEntries.add(newEntry);
        if (item.hasCheckmark) markedPaid++;
      }
    }

    var next = _data.copyWith(entries: updatedEntries);
    var pixChanged = false;

    if (preview.amountCents != null) {
      next = next.copyWith(
        mode: PaymentBillingMode.perPerson,
        perPersonCents: preview.amountCents!,
      );
      _amountController.text =
          SessionPaymentCalculator.formatCentsBrl(preview.amountCents!);
    }
    if (preview.pixKey != null && preview.pixKey!.isNotEmpty) {
      next = next.copyWith(
        pixKey: preview.pixKey!,
        pixKeyType: PixKeyType.auto,
      );
      _pixKeyController.text = preview.pixKey!;
      _pixKeyType = PixKeyType.auto;
      pixChanged = true;
    }
    if (preview.receiverName != null && preview.receiverName!.isNotEmpty) {
      next = next.copyWith(receiverName: preview.receiverName!);
      _receiverNameController.text = preview.receiverName!;
      pixChanged = true;
    }

    await _updateData(next, savePixDefaults: pixChanged);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Lista aplicada ($markedPaid marcado(s) como pago).'),
      ),
    );
  }

  Future<void> _shareOrCopyMessage({
    required String title,
    required String message,
  }) async {
    final tokens = context.appTokens;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.surface,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.of(ctx).viewInsets.bottom + 16,
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.surfaceAlt,
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    border: Border.all(color: tokens.border),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      message,
                      style: TextStyle(
                        fontFamily: tokens.bodyFontFamily,
                        fontSize: 13,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: message));
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Mensagem copiada!')),
                        );
                      },
                      icon: const Icon(Icons.copy),
                      label: const Text('Copiar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        Navigator.of(ctx).pop();
                        await Share.share(message);
                      },
                      icon: const Icon(Icons.share),
                      label: const Text('Compartilhar'),
                    ),
                  ),
                ],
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
    final summary = SessionPaymentCalculator.summarize(_data);
    final canPix = PixBrCodeGenerator.canGenerate(
      pixKey: _data.pixKey,
      pixKeyType: _data.pixKeyType,
      receiverName: _data.receiverName,
      receiverCity: _data.receiverCity,
    );

    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: AppBar(
        backgroundColor: tokens.surface,
        title: const Text('Pagamento'),
        actions: [
          IconButton(
            tooltip: 'Colar lista',
            icon: const Icon(Icons.content_paste_go),
            onPressed: _isLoading ? null : _showPastePaymentDialog,
          ),
          IconButton(
            tooltip: 'Incluir pessoa',
            icon: const Icon(Icons.person_add_alt_1),
            onPressed: _isLoading ? null : _showAddPersonDialog,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildSummaryCard(tokens, summary, canPix),
                const SizedBox(height: 12),
                _buildBillingModeCard(tokens),
                const SizedBox(height: 12),
                _buildPixCard(tokens, canPix),
                const SizedBox(height: 12),
                _buildActionsRow(tokens),
                const SizedBox(height: 16),
                Text(
                  'Jogadores (${_data.entries.length})',
                  style: TextStyle(
                    fontFamily: tokens.bodyFontFamily,
                    color: tokens.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                if (_data.entries.isEmpty)
                  AppCard(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Nenhum jogador na lista. Inclua acima ou cole a lista do WhatsApp.',
                        style: TextStyle(color: tokens.textMuted),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  ...List.generate(
                    _data.entries.length,
                    (i) => _buildEntryTile(tokens, i, _data.entries[i]),
                  ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }

  Widget _buildSummaryCard(
    AppThemeTokens tokens,
    PaymentSummary summary,
    bool canPix,
  ) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.session.title,
            style: TextStyle(
              fontFamily: tokens.bodyFontFamily,
              color: tokens.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          if (_data.mode == PaymentBillingMode.free)
            Text(
              'Quadra de graça — sem cobrança.',
              style: TextStyle(color: tokens.textMuted),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: _metric(
                    tokens,
                    'Valor/pessoa',
                    'R\$ ${SessionPaymentCalculator.formatCentsBrl(summary.amountPerPersonCents)}',
                  ),
                ),
                Expanded(
                  child: _metric(
                    tokens,
                    'Pagos',
                    '${summary.paidCount}/${summary.payingCount}',
                  ),
                ),
                Expanded(
                  child: _metric(
                    tokens,
                    'Falta',
                    'R\$ ${SessionPaymentCalculator.formatCentsBrl(summary.totalMissingCents)}',
                  ),
                ),
              ],
            ),
            if (summary.exemptCount > 0) ...[
              const SizedBox(height: 6),
              Text(
                '${summary.exemptCount} isento(s)',
                style: TextStyle(color: tokens.textMuted, fontSize: 12),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              canPix
                  ? 'Pix Copia e Cola ativo nas mensagens.'
                  : 'Preencha chave, nome e cidade para incluir Pix Copia e Cola.',
              style: TextStyle(
                color: canPix ? tokens.accentText : tokens.textMuted,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _metric(AppThemeTokens tokens, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: tokens.textMuted, fontSize: 12)),
        Text(
          value,
          style: TextStyle(
            color: tokens.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildBillingModeCard(AppThemeTokens tokens) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Como cobrar',
            style: TextStyle(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Por pessoa'),
                selected: _data.mode == PaymentBillingMode.perPerson,
                onSelected: (_) => _onModeChanged(PaymentBillingMode.perPerson),
              ),
              ChoiceChip(
                label: const Text('Dividir quadra'),
                selected: _data.mode == PaymentBillingMode.splitTotal,
                onSelected: (_) =>
                    _onModeChanged(PaymentBillingMode.splitTotal),
              ),
              ChoiceChip(
                label: const Text('Quadra de graça'),
                selected: _data.mode == PaymentBillingMode.free,
                onSelected: (_) => _onModeChanged(PaymentBillingMode.free),
              ),
            ],
          ),
          if (_data.mode != PaymentBillingMode.free) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: _data.mode == PaymentBillingMode.splitTotal
                    ? 'Total da quadra (R\$)'
                    : 'Valor por pessoa (R\$)',
                hintText: 'Ex.: 12,50',
                prefixText: 'R\$ ',
                border: const OutlineInputBorder(),
              ),
              onChanged: _onAmountChanged,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPixCard(AppThemeTokens tokens, bool canPix) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: ExpansionTile(
          initiallyExpanded: _pixExpanded,
          onExpansionChanged: (v) => setState(() => _pixExpanded = v),
          leading: Icon(
            Icons.pix,
            color: canPix ? tokens.accent : tokens.textMuted,
          ),
          title: Text(
            'Dados do Pix',
            style: TextStyle(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            _data.pixKey.trim().isNotEmpty
                ? _data.pixKey.trim()
                : 'Configure uma vez para reutilizar',
            style: TextStyle(color: tokens.textMuted, fontSize: 12),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _pixKeyController,
                    decoration: const InputDecoration(
                      labelText: 'Chave Pix',
                      hintText: 'E-mail, telefone, CPF/CNPJ ou aleatória',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<PixKeyType>(
                    key: ValueKey(_pixKeyType),
                    initialValue: _pixKeyType,
                    decoration: const InputDecoration(
                      labelText: 'Tipo da chave Pix',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: PixKeyType.auto,
                        child: Text('Automático'),
                      ),
                      DropdownMenuItem(
                        value: PixKeyType.cpf,
                        child: Text('CPF'),
                      ),
                      DropdownMenuItem(
                        value: PixKeyType.cnpj,
                        child: Text('CNPJ'),
                      ),
                      DropdownMenuItem(
                        value: PixKeyType.phone,
                        child: Text('Telefone'),
                      ),
                      DropdownMenuItem(
                        value: PixKeyType.email,
                        child: Text('E-mail'),
                      ),
                      DropdownMenuItem(
                        value: PixKeyType.random,
                        child: Text('Aleatória (EVP)'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _pixKeyType = value);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _receiverNameController,
                    decoration: const InputDecoration(
                      labelText: 'Nome de quem recebe',
                      hintText: 'Ex.: Ana Silva',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _receiverCityController,
                    decoration: const InputDecoration(
                      labelText: 'Cidade de quem recebe',
                      hintText: 'Ex.: Sao Paulo',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _savePixFields,
                    icon: const Icon(Icons.save),
                    label: const Text('Salvar dados do Pix'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionsRow(AppThemeTokens tokens) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              final msg = SessionPaymentCalculator.formatFullListMessage(_data);
              _shareOrCopyMessage(title: 'Enviar lista', message: msg);
            },
            icon: const Icon(Icons.list_alt),
            label: const Text('Enviar lista'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton.icon(
            onPressed: () {
              final msg = SessionPaymentCalculator.formatDebtorsMessage(_data);
              _shareOrCopyMessage(title: 'Enviar devedores', message: msg);
            },
            icon: const Icon(Icons.send),
            label: const Text('Enviar devedores'),
          ),
        ),
      ],
    );
  }

  Widget _buildEntryTile(
    AppThemeTokens tokens,
    int index,
    SessionPaymentEntry entry,
  ) {
    final isExempt = entry.exempt;
    final isPaid = entry.paid && !isExempt;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        children: [
          Checkbox(
            value: isPaid,
            onChanged: isExempt ? null : (_) => _togglePaid(index),
            activeColor: Colors.green,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.name,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                    decoration:
                        isExempt ? TextDecoration.lineThrough : TextDecoration.none,
                  ),
                ),
                if (isExempt)
                  Text(
                    (entry.exemptReason ?? '').trim().isNotEmpty
                        ? 'Isento: ${entry.exemptReason}'
                        : 'Isento',
                    style: TextStyle(color: tokens.textMuted, fontSize: 12),
                  )
                else if (isPaid)
                  const Text(
                    'Pago ✅',
                    style: TextStyle(color: Colors.green, fontSize: 12),
                  ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _toggleExemptDialog(index),
            child: Text(isExempt ? 'Cobrar' : 'Isento'),
          ),
          IconButton(
            tooltip: 'Remover',
            icon: Icon(Icons.delete_outline, color: tokens.textMuted, size: 20),
            onPressed: () => _removeEntry(index),
          ),
        ],
      ),
    );
  }
}

class _ExemptDialog extends StatefulWidget {
  final String playerName;
  final String initialReason;

  const _ExemptDialog({
    required this.playerName,
    required this.initialReason,
  });

  @override
  State<_ExemptDialog> createState() => _ExemptDialogState();
}

class _ExemptDialogState extends State<_ExemptDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialReason);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Isentar ${widget.playerName}'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Motivo (opcional)',
          hintText: 'Ex.: Goleiro, convidado, pagou a bola...',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Marcar isento'),
        ),
      ],
    );
  }
}

class _AddPersonDialog extends StatefulWidget {
  final List<PlayerModel> availablePlayers;

  const _AddPersonDialog({required this.availablePlayers});

  @override
  State<_AddPersonDialog> createState() => _AddPersonDialogState();
}

class _AddPersonDialogState extends State<_AddPersonDialog> {
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submitManual() {
    final clean = _nameController.text.trim();
    if (clean.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pop(
      SessionPaymentEntry(
        playerId: 'manual:${DateTime.now().microsecondsSinceEpoch}',
        name: clean,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Incluir na cobrança'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nome avulso',
                hintText: 'Digite o nome',
              ),
              onSubmitted: (_) => _submitManual(),
            ),
            if (widget.availablePlayers.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Ou escolha do elenco:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: widget.availablePlayers.length,
                    itemBuilder: (_, i) {
                      final p = widget.availablePlayers[i];
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(p.name),
                        trailing: const Icon(Icons.add_circle_outline),
                        onTap: () => Navigator.of(context).pop(
                          SessionPaymentEntry(playerId: p.id, name: p.name),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submitManual,
          child: const Text('Adicionar'),
        ),
      ],
    );
  }
}

class _PastePaymentDialog extends StatefulWidget {
  const _PastePaymentDialog();

  @override
  State<_PastePaymentDialog> createState() => _PastePaymentDialogState();
}

class _PastePaymentDialogState extends State<_PastePaymentDialog> {
  final _textController = TextEditingController();
  PaymentPastePreview? _preview;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final preview = _preview;
    return AlertDialog(
      title: const Text('Colar lista de pagamento'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _textController,
                maxLines: 6,
                decoration: const InputDecoration(
                  hintText: 'Cole a lista do WhatsApp com ✅, 💸 e Pix:...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: () {
                    final parsed = SessionPaymentCalculator.parsePaymentPaste(
                      _textController.text,
                    );
                    setState(() => _preview = parsed);
                  },
                  icon: const Icon(Icons.preview, size: 18),
                  label: const Text('Ler e pré-visualizar'),
                ),
              ),
              if (preview != null) ...[
                const Divider(height: 20),
                Text(
                  'Prévia antes de aplicar',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                if (preview.amountCents != null)
                  Text(
                    'Valor detectado: R\$ ${SessionPaymentCalculator.formatCentsBrl(preview.amountCents!)}',
                  ),
                if (preview.pixKey != null)
                  Text('Chave Pix: ${preview.pixKey}'),
                if (preview.receiverName != null)
                  Text('Recebedor: ${preview.receiverName}'),
                Text(
                  'Pagos (✅): ${preview.checkedEntries.length} de ${preview.entries.where((e) => !e.isSubstitute).length}',
                ),
                if (preview.checkedEntries.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    preview.checkedEntries
                        .map((e) => '• ${e.name} ✅')
                        .join('\n'),
                    style: TextStyle(
                      fontSize: 13,
                      color: tokens.textMuted,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final parsed = _preview ??
                SessionPaymentCalculator.parsePaymentPaste(
                  _textController.text,
                );
            Navigator.of(context).pop(parsed);
          },
          child: const Text('Aplicar'),
        ),
      ],
    );
  }
}
