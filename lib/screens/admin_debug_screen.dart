import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../app/app_services.dart';
import '../domain/services/diagnostics_service.dart';
import '../theme/app_theme_tokens.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_state_views.dart';

class AdminDebugScreen extends StatefulWidget {
  final String groupId;

  const AdminDebugScreen({
    super.key,
    required this.groupId,
  });

  @override
  State<AdminDebugScreen> createState() => _AdminDebugScreenState();
}

class _AdminDebugScreenState extends State<AdminDebugScreen> {

  bool _isLoading = true;
  bool _isActionRunning = false;
  CacheSyncStatus? _status;
  Map<String, String> _storageDump = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final diagnostics = AppServices.instance.diagnostics;

    final status = diagnostics != null ? await diagnostics.getStatus() : null;
    final dump = diagnostics != null ? await diagnostics.getDebugStorageDump() : <String, String>{};

    if (mounted) {
      setState(() {
        _status = status;
        _storageDump = dump;
        _isLoading = false;
      });
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Nunca sincronizado';
    final formatter = DateFormat('dd/MM/yyyy HH:mm:ss');
    return formatter.format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final diagnosticsActive = AppServices.instance.diagnostics != null;
    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: AppBar(
        backgroundColor:
            tokens.headerGradient == null ? tokens.headerBg : Colors.transparent,
        flexibleSpace: tokens.headerGradient != null
            ? Container(decoration: BoxDecoration(gradient: tokens.headerGradient))
            : null,
        iconTheme: IconThemeData(color: tokens.headerText),
        title: Text(
          'Admin & Debug de Cache',
          style: tokens.displayStyle(fontSize: 20, color: tokens.headerText),
        ),
        centerTitle: true,
        actions: [
          if (diagnosticsActive)
            IconButton(
              icon: Icon(Icons.refresh, color: tokens.headerText),
              tooltip: 'Atualizar Status',
              onPressed: _isLoading || _isActionRunning ? null : _loadData,
            ),
        ],
      ),
      body: _isLoading
          ? const AppLoadingState()
          : RefreshIndicator(
              color: tokens.accent,
              backgroundColor: tokens.surface,
              onRefresh: diagnosticsActive ? _loadData : () async {},
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (diagnosticsActive) ...[
                    _buildSupabaseConnectionCard(tokens),
                    const SizedBox(height: 16),
                    _buildCacheStatusCard(tokens),
                    const SizedBox(height: 16),
                    _buildStorageInspectorCard(tokens),
                  ] else ...[
                    const AppEmptyState(
                      icon: Icons.build_outlined,
                      title: 'Recurso de diagnóstico desativado.',
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildSupabaseConnectionCard(AppThemeTokens tokens) {
    final isOnline = _status?.isSupabaseConnected ?? false;
    final ping = _status?.pingMs;
    final error = _status?.connectionError;
    final statusColor = isOnline ? tokens.success : tokens.error;

    return AppCard(
      padding: const EdgeInsets.all(16),
      borderColor: statusColor.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isOnline ? Icons.cloud_done : Icons.cloud_off,
                color: statusColor,
              ),
              const SizedBox(width: 8),
              Text(
                'Conectividade Supabase',
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(tokens.chipRadius),
                ),
                child: Text(
                  isOnline ? 'ONLINE' : 'OFFLINE',
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          if (ping != null) ...[
            const SizedBox(height: 12),
            Text(
              'Latência (Ping): ${ping}ms',
              style: TextStyle(color: tokens.textMuted, fontSize: 13),
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: tokens.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(tokens.controlRadius),
              ),
              child: Text(
                'Erro de conexão: $error',
                style: TextStyle(color: tokens.error, fontSize: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCacheStatusCard(AppThemeTokens tokens) {
    final hasPending = _status?.hasPendingChanges ?? false;
    final lastSync = _status?.lastCloudSyncAt;
    final lastFetch = _status?.lastCloudFetchAt;
    final totalKeys = _status?.localKeysCount ?? 0;
    final syncColor = hasPending ? tokens.warning : tokens.success;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.storage, color: tokens.accentText),
              const SizedBox(width: 8),
              Text(
                'Status do Cache (SharedPreferences)',
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Divider(color: tokens.border, height: 24),
          Row(
            children: [
              Icon(
                hasPending ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                color: syncColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasPending
                      ? 'Existem modificações locais não enviadas para a nuvem.'
                      : 'Cache local 100% atualizado com o Supabase.',
                  style: TextStyle(
                    color: syncColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildInfoRow(tokens, 'Último envio para a nuvem (Push):', _formatDate(lastSync)),
          const SizedBox(height: 6),
          _buildInfoRow(tokens, 'Último download da nuvem (Pull):', _formatDate(lastFetch)),
          const SizedBox(height: 6),
          _buildInfoRow(tokens, 'Total de chaves no SharedPreferences:', '$totalKeys chaves salvas'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(AppThemeTokens tokens, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: tokens.textMuted, fontSize: 12)),
        Text(
          value,
          style: TextStyle(
            color: tokens.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildStorageInspectorCard(AppThemeTokens tokens) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        iconColor: tokens.accentText,
        collapsedIconColor: tokens.textMuted,
        title: Text(
          'Inspetor de Dados (${_storageDump.length} Chaves)',
          style: TextStyle(color: tokens.textPrimary, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Toque para inspecionar os valores salvos no SharedPreferences',
          style: TextStyle(color: tokens.textMuted, fontSize: 12),
        ),
        children: [
          Container(
            constraints: const BoxConstraints(maxHeight: 350),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _storageDump.entries.length,
              separatorBuilder: (_, __) => Divider(color: tokens.border),
              itemBuilder: (context, index) {
                final entry = _storageDump.entries.elementAt(index);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.key,
                        style: TextStyle(
                          color: tokens.accentText,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.value,
                        style: TextStyle(
                          color: tokens.textMuted,
                          fontSize: 12,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
