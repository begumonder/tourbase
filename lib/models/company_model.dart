class Company {
  final int id;
  final String name;
  final String status;
  final String planType;
  final int? staffCount;
  final int? ticketCount;
  final DateTime? createdAt;
  final DateTime? subscriptionEndDate;

  const Company({
    required this.id,
    required this.name,
    required this.status,
    required this.planType,
    this.staffCount,
    this.ticketCount,
    this.createdAt,
    this.subscriptionEndDate,
  });

  bool get isActive => status == 'active';

  factory Company.fromJson(Map<String, dynamic> json) {
    return Company(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? '',
      status: json['status']?.toString() ?? 'active',
      planType: json['plan_type']?.toString() ?? 'basic',
      staffCount: json['profiles'] != null
          ? (json['profiles'] as List?)?.length
          : null,
      ticketCount: json['tickets'] != null
          ? (json['tickets'] as List?)?.length
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
      subscriptionEndDate: json['subscription_end_date'] != null
          ? DateTime.tryParse(json['subscription_end_date'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'status': status,
        'plan_type': planType,
      };
}
