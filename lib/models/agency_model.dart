class Agency {
  final int id;
  final int companyId;
  final String name;
  final bool isActive;
  final DateTime? createdAt;

  Agency({
    required this.id,
    required this.companyId,
    required this.name,
    this.isActive = true,
    this.createdAt,
  });

  factory Agency.fromJson(Map<String, dynamic> json) {
    return Agency(
      id: json['id'] as int,
      companyId: json['company_id'] as int,
      name: json['name']?.toString() ?? '',
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'company_id': companyId,
      'name': name,
      'is_active': isActive,
    };
  }

  Agency copyWith({
    int? id,
    int? companyId,
    String? name,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return Agency(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      name: name ?? this.name,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
