class Employee {
  final dynamic id;
  final int companyId;
  final String name;
  final String role; // 'driver', 'guide'
  final String phone;
  final bool isActive;
  final DateTime? createdAt;

  Employee({
    required this.id,
    required this.companyId,
    required this.name,
    this.role = 'driver',
    this.phone = '',
    this.isActive = true,
    this.createdAt,
  });

  String get roleLabel {
    switch (role) {
      case 'driver': return 'Şoför';
      case 'guide': return 'Rehber';
      default: return role;
    }
  }

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id'],
      companyId: int.tryParse(json['company_id']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? '',
      role: json['role']?.toString() ?? 'driver',
      phone: json['phone']?.toString() ?? '',
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'company_id': companyId,
      'name': name,
      'role': role,
      'phone': phone,
      'is_active': isActive,
    };
  }

  Employee copyWith({
    dynamic id,
    int? companyId,
    String? name,
    String? role,
    String? phone,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return Employee(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      name: name ?? this.name,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
