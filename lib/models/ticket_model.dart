class Ticket {
  final dynamic id;
  final String ticketNo;
  final String customerName;
  final String tourType;
  final String hotel;
  final String date;
  final String phone;
  final String pax;
  final String pickupPlace;
  final double balance;
  final double total;
  final double deposit;
  final String currency; // 'EUR', 'USD', 'TRY'
  final String notes;
  final int companyId;
  final int? agencyId;
  final String ticketType; // 'online' or 'manual'
  final DateTime? createdAt;

  Ticket({
    required this.id,
    required this.ticketNo,
    required this.customerName,
    required this.tourType,
    required this.hotel,
    required this.date,
    required this.phone,
    required this.pax,
    required this.pickupPlace,
    required this.balance,
    this.total = 0.0,
    this.deposit = 0.0,
    this.currency = 'EUR',
    required this.notes,
    required this.companyId,
    this.agencyId,
    this.ticketType = 'online',
    this.createdAt,
  });

  String get currencySymbol {
    switch (currency) {
      case 'USD': return '\$';
      case 'TRY': return '₺';
      case 'EUR':
      default: return '€';
    }
  }

  String get balanceFormatted => '${balance.toStringAsFixed(2)} $currencySymbol';
  String get totalFormatted => '${total.toStringAsFixed(2)} $currencySymbol';
  String get depositFormatted => '${deposit.toStringAsFixed(2)} $currencySymbol';

  factory Ticket.fromJson(Map<String, dynamic> json) {
    double parsedBalance = 0.0;
    var b = json['balance'];
    if (b is num) {
      parsedBalance = b.toDouble();
    } else if (b is String) {
      parsedBalance = double.tryParse(b.replaceAll(RegExp(r'[^0-9.-]'), '')) ?? 0.0;
    }

    double parsedTotal = 0.0;
    var t = json['total'];
    if (t is num) parsedTotal = t.toDouble();
    else if (t is String) parsedTotal = double.tryParse(t.replaceAll(RegExp(r'[^0-9.-]'), '')) ?? 0.0;

    double parsedDeposit = 0.0;
    var d = json['deposit'];
    if (d is num) parsedDeposit = d.toDouble();
    else if (d is String) parsedDeposit = double.tryParse(d.replaceAll(RegExp(r'[^0-9.-]'), '')) ?? 0.0;

    return Ticket(
      id: json['id'],
      ticketNo: json['ticket_no']?.toString() ?? '',
      customerName: json['musteri_adi']?.toString() ?? '',
      tourType: json['tur']?.toString() ?? '',
      hotel: json['otel']?.toString() ?? '',
      date: json['tarih']?.toString() ?? '',
      phone: json['telefon']?.toString() ?? '',
      pax: json['pax']?.toString() ?? '',
      pickupPlace: json['pickup']?.toString() ?? '',
      balance: parsedBalance,
      total: parsedTotal,
      deposit: parsedDeposit,
      currency: json['currency']?.toString() ?? 'EUR',
      notes: json['not_alani']?.toString() ?? '',
      companyId: int.tryParse(json['company_id']?.toString() ?? '0') ?? 0,
      agencyId: json['agency_id'] != null ? int.tryParse(json['agency_id'].toString()) : null,
      ticketType: json['ticket_type']?.toString() ?? 'online',
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ticket_no': ticketNo,
      'musteri_adi': customerName,
      'tur': tourType,
      'otel': hotel,
      'tarih': date,
      'telefon': phone,
      'pax': pax,
      'pickup': pickupPlace,
      'balance': balance,
      'total': total,
      'deposit': deposit,
      'currency': currency,
      'not_alani': notes,
      'company_id': companyId,
      if (ticketType != 'online') 'ticket_type': ticketType,
      if (agencyId != null) 'agency_id': agencyId,
    };
  }

  Ticket copyWith({
    dynamic id,
    String? ticketNo,
    String? customerName,
    String? tourType,
    String? hotel,
    String? date,
    String? phone,
    String? pax,
    String? pickupPlace,
    double? balance,
    double? total,
    double? deposit,
    String? currency,
    String? notes,
    int? companyId,
    int? agencyId,
    String? ticketType,
    DateTime? createdAt,
  }) {
    return Ticket(
      id: id ?? this.id,
      ticketNo: ticketNo ?? this.ticketNo,
      customerName: customerName ?? this.customerName,
      tourType: tourType ?? this.tourType,
      hotel: hotel ?? this.hotel,
      date: date ?? this.date,
      phone: phone ?? this.phone,
      pax: pax ?? this.pax,
      pickupPlace: pickupPlace ?? this.pickupPlace,
      balance: balance ?? this.balance,
      total: total ?? this.total,
      deposit: deposit ?? this.deposit,
      currency: currency ?? this.currency,
      notes: notes ?? this.notes,
      companyId: companyId ?? this.companyId,
      agencyId: agencyId ?? this.agencyId,
      ticketType: ticketType ?? this.ticketType,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
