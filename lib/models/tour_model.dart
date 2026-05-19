class Tour {
  final dynamic id;
  final int companyId;
  final String tourName;
  final String tourDate;
  final String tourLanguage;
  final int? driverId;
  final int? guideId;
  final String notes;
  final DateTime? createdAt;

  Tour({
    required this.id,
    required this.companyId,
    required this.tourName,
    required this.tourDate,
    this.tourLanguage = 'EN',
    this.driverId,
    this.guideId,
    this.notes = '',
    this.createdAt,
  });

  factory Tour.fromJson(Map<String, dynamic> json) {
    return Tour(
      id: json['id'],
      companyId: int.tryParse(json['company_id']?.toString() ?? '0') ?? 0,
      tourName: json['tour_name']?.toString() ?? '',
      tourDate: json['tour_date']?.toString() ?? '',
      tourLanguage: json['tour_language']?.toString() ?? 'EN',
      driverId: json['driver_id'] != null ? int.tryParse(json['driver_id'].toString()) : null,
      guideId: json['guide_id'] != null ? int.tryParse(json['guide_id'].toString()) : null,
      notes: json['notes']?.toString() ?? '',
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'company_id': companyId,
      'tour_name': tourName,
      'tour_date': tourDate,
      'tour_language': tourLanguage,
      if (driverId != null) 'driver_id': driverId,
      if (guideId != null) 'guide_id': guideId,
      'notes': notes,
    };
  }

  Tour copyWith({
    dynamic id,
    int? companyId,
    String? tourName,
    String? tourDate,
    String? tourLanguage,
    int? driverId,
    int? guideId,
    String? notes,
    DateTime? createdAt,
  }) {
    return Tour(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      tourName: tourName ?? this.tourName,
      tourDate: tourDate ?? this.tourDate,
      tourLanguage: tourLanguage ?? this.tourLanguage,
      driverId: driverId ?? this.driverId,
      guideId: guideId ?? this.guideId,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
