import '../utils/pix_brcode_generator.dart';

/// Modo de cobrança da pelada.
enum PaymentBillingMode {
  /// Valor fixo por pessoa (não-isenta).
  perPerson,

  /// Total da quadra dividido igualmente entre não-isentos, arredondado para
  /// cima no centavo.
  splitTotal,

  /// Quadra de graça (sem cobrança).
  free;

  String toJson() => name;

  static PaymentBillingMode fromJson(String? raw) {
    switch (raw) {
      case 'splitTotal':
        return PaymentBillingMode.splitTotal;
      case 'free':
        return PaymentBillingMode.free;
      case 'perPerson':
      default:
        return PaymentBillingMode.perPerson;
    }
  }
}

/// Dados reutilizáveis de quem recebe o Pix.
class PixReceiverDefaults {
  final String pixKey;
  final PixKeyType pixKeyType;
  final String receiverName;
  final String receiverCity;

  const PixReceiverDefaults({
    this.pixKey = '',
    this.pixKeyType = PixKeyType.auto,
    this.receiverName = '',
    this.receiverCity = '',
  });

  bool get isEmpty =>
      pixKey.trim().isEmpty &&
      receiverName.trim().isEmpty &&
      receiverCity.trim().isEmpty;

  Map<String, dynamic> toJson() => {
        'pixKey': pixKey,
        if (pixKeyType != PixKeyType.auto) 'pixKeyType': pixKeyType.name,
        'receiverName': receiverName,
        'receiverCity': receiverCity,
      };

  factory PixReceiverDefaults.fromJson(Map<String, dynamic> json) {
    return PixReceiverDefaults(
      pixKey: (json['pixKey'] ?? '').toString(),
      pixKeyType: PixKeyType.fromName(json['pixKeyType']?.toString()),
      receiverName: (json['receiverName'] ?? '').toString(),
      receiverCity: (json['receiverCity'] ?? '').toString(),
    );
  }
}

/// Uma pessoa na lista de pagamento da pelada.
class SessionPaymentEntry {
  final String playerId;
  final String name;
  final bool paid;
  final bool exempt;
  final String? exemptReason;

  const SessionPaymentEntry({
    required this.playerId,
    required this.name,
    this.paid = false,
    this.exempt = false,
    this.exemptReason,
  });

  SessionPaymentEntry copyWith({
    String? playerId,
    String? name,
    bool? paid,
    bool? exempt,
    String? exemptReason,
    bool clearExemptReason = false,
  }) {
    return SessionPaymentEntry(
      playerId: playerId ?? this.playerId,
      name: name ?? this.name,
      paid: paid ?? this.paid,
      exempt: exempt ?? this.exempt,
      exemptReason:
          clearExemptReason ? null : (exemptReason ?? this.exemptReason),
    );
  }

  Map<String, dynamic> toJson() => {
        'playerId': playerId,
        'name': name,
        'paid': paid,
        'exempt': exempt,
        if (exemptReason != null && exemptReason!.trim().isNotEmpty)
          'exemptReason': exemptReason!.trim(),
      };

  factory SessionPaymentEntry.fromJson(Map<String, dynamic> json) {
    final reason = json['exemptReason']?.toString();
    return SessionPaymentEntry(
      playerId: (json['playerId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      paid: json['paid'] == true,
      exempt: json['exempt'] == true,
      exemptReason: (reason != null && reason.trim().isNotEmpty) ? reason : null,
    );
  }
}

/// Estado completo de pagamento de uma pelada.
class SessionPaymentData {
  final String sessionId;
  final PaymentBillingMode mode;
  final int perPersonCents;
  final int totalCourtCents;
  final String pixKey;
  final PixKeyType pixKeyType;
  final String receiverName;
  final String receiverCity;
  final String? headerTitle;
  final String? headerSchedule;
  final String? headerLocation;
  final List<SessionPaymentEntry> entries;
  final String? updatedAt;

  const SessionPaymentData({
    required this.sessionId,
    this.mode = PaymentBillingMode.perPerson,
    this.perPersonCents = 0,
    this.totalCourtCents = 0,
    this.pixKey = '',
    this.pixKeyType = PixKeyType.auto,
    this.receiverName = '',
    this.receiverCity = '',
    this.headerTitle,
    this.headerSchedule,
    this.headerLocation,
    this.entries = const [],
    this.updatedAt,
  });

  SessionPaymentData copyWith({
    String? sessionId,
    PaymentBillingMode? mode,
    int? perPersonCents,
    int? totalCourtCents,
    String? pixKey,
    PixKeyType? pixKeyType,
    String? receiverName,
    String? receiverCity,
    String? headerTitle,
    String? headerSchedule,
    String? headerLocation,
    List<SessionPaymentEntry>? entries,
    String? updatedAt,
  }) {
    return SessionPaymentData(
      sessionId: sessionId ?? this.sessionId,
      mode: mode ?? this.mode,
      perPersonCents: perPersonCents ?? this.perPersonCents,
      totalCourtCents: totalCourtCents ?? this.totalCourtCents,
      pixKey: pixKey ?? this.pixKey,
      pixKeyType: pixKeyType ?? this.pixKeyType,
      receiverName: receiverName ?? this.receiverName,
      receiverCity: receiverCity ?? this.receiverCity,
      headerTitle: headerTitle ?? this.headerTitle,
      headerSchedule: headerSchedule ?? this.headerSchedule,
      headerLocation: headerLocation ?? this.headerLocation,
      entries: entries ?? this.entries,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'sessionId': sessionId,
        'mode': mode.toJson(),
        'perPersonCents': perPersonCents,
        'totalCourtCents': totalCourtCents,
        'pixKey': pixKey,
        if (pixKeyType != PixKeyType.auto) 'pixKeyType': pixKeyType.name,
        'receiverName': receiverName,
        'receiverCity': receiverCity,
        if (headerTitle != null && headerTitle!.trim().isNotEmpty)
          'headerTitle': headerTitle!.trim(),
        if (headerSchedule != null && headerSchedule!.trim().isNotEmpty)
          'headerSchedule': headerSchedule!.trim(),
        if (headerLocation != null && headerLocation!.trim().isNotEmpty)
          'headerLocation': headerLocation!.trim(),
        'entries': entries.map((e) => e.toJson()).toList(),
        if (updatedAt != null) 'updatedAt': updatedAt,
      };

  factory SessionPaymentData.fromJson(Map<String, dynamic> json) {
    final rawEntries = json['entries'];
    final entries = <SessionPaymentEntry>[];
    if (rawEntries is List) {
      for (final item in rawEntries) {
        if (item is Map) {
          entries.add(
            SessionPaymentEntry.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    int readInt(String key) {
      final v = json[key];
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v?.toString() ?? '') ?? 0;
    }

    return SessionPaymentData(
      sessionId: (json['sessionId'] ?? '').toString(),
      mode: PaymentBillingMode.fromJson(json['mode']?.toString()),
      perPersonCents: readInt('perPersonCents'),
      totalCourtCents: readInt('totalCourtCents'),
      pixKey: (json['pixKey'] ?? '').toString(),
      pixKeyType: PixKeyType.fromName(json['pixKeyType']?.toString()),
      receiverName: (json['receiverName'] ?? '').toString(),
      receiverCity: (json['receiverCity'] ?? '').toString(),
      headerTitle: json['headerTitle']?.toString(),
      headerSchedule: json['headerSchedule']?.toString(),
      headerLocation: json['headerLocation']?.toString(),
      entries: entries,
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}
