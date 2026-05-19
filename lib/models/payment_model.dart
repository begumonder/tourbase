class Payment {
  final dynamic id;
  final int companyId;
  final int agencyId;
  final double amount;
  final String currency;
  final String paymentDate;
  final String notes;
  final DateTime? createdAt;

  Payment({
    required this.id,
    required this.companyId,
    required this.agencyId,
    required this.amount,
    this.currency = 'EUR',
    required this.paymentDate,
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

  String get amountFormatted => '${amount.toStringAsFixed(2)} $currencySymbol';

  factory Payment.fromJson(Map<String, dynamic> json) {
    double parsedAmount = 0.0;
    var a = json['amount'];
    if (a is num) parsedAmount = a.toDouble();
    else if (a is String) parsedAmount = double.tryParse(a) ?? 0.0;

    return Payment(
      id: json['id'],
      companyId: int.tryParse(json['company_id']?.toString() ?? '0') ?? 0,
      agencyId: int.tryParse(json['agency_id']?.toString() ?? '0') ?? 0,
      amount: parsedAmount,
      currency: json['currency']?.toString() ?? 'EUR',
      paymentDate: json['payment_date']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'company_id': companyId,
      'agency_id': agencyId,
      'amount': amount,
      'currency': currency,
      'payment_date': paymentDate,
      'notes': notes,
    };
  }
}
