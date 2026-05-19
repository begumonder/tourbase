class TourTicket {
  final dynamic id;
  final int tourId;
  final int companyId;
  final String customerName;
  final String phone;
  final String hotel;
  final String pickupPlace;
  final String pax;
  final double balance;
  final String currency;
  final String notes;
  final DateTime? createdAt;

  TourTicket({
    required this.id,
    required this.tourId,
    required this.companyId,
    required this.customerName,
    this.phone = '',
    this.hotel = '',
    this.pickupPlace = '',
    this.pax = '1-0-0',
    this.balance = 0.0,
    this.currency = 'EUR',
    this.notes = '',
    this.createdAt,
  });

  String get currencySymbol {
    switch (currency) {
      case 'USD': return '\$';
      case 'TRY': return '₺';
      default: return '€';
    }
  }

  String get balanceFormatted => '${balance.toStringAsFixed(2)} $currencySymbol';

  factory TourTicket.fromJson(Map<String, dynamic> json) {
    double parsedBalance = 0.0;
    var b = json['balance'];
    if (b is num) parsedBalance = b.toDouble();
    else if (b is String) parsedBalance = double.tryParse(b) ?? 0.0;

    return TourTicket(
      id: json['id'],
      tourId: int.tryParse(json['tour_id']?.toString() ?? '0') ?? 0,
      companyId: int.tryParse(json['company_id']?.toString() ?? '0') ?? 0,
      customerName: json['customer_name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      hotel: json['hotel']?.toString() ?? '',
      pickupPlace: json['pickup_place']?.toString() ?? '',
      pax: json['pax']?.toString() ?? '1-0-0',
      balance: parsedBalance,
      currency: json['currency']?.toString() ?? 'EUR',
      notes: json['notes']?.toString() ?? '',
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'tour_id': tourId,
      'company_id': companyId,
      'customer_name': customerName,
      'phone': phone,
      'hotel': hotel,
      'pickup_place': pickupPlace,
      'pax': pax,
      'balance': balance,
      'currency': currency,
      'notes': notes,
    };
  }
}
