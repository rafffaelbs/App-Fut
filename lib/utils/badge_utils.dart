/// O jogador já tem o prêmio [badgeId] na lista [badges] (formato salvo:
/// mapas com `id`, `icon` e `title`)? Prêmios sem id nunca contam como iguais.
bool hasManualBadge(List<dynamic> badges, String? badgeId) =>
    badgeId != null && badges.any((b) => b is Map && b['id'] == badgeId);
