class AcaraModel {
  final int? id;
  final int klienId;
  final DateTime tanggalAcara;
  final int totalBiaya;
  final bool statusLunas;

  AcaraModel({
    this.id,
    required this.klienId,
    required this.tanggalAcara,
    required this.totalBiaya,
    required this.statusLunas,
  });

  bool get isLunas => statusLunas;

  factory AcaraModel.fromMap(Map<String, dynamic> map) {
    return AcaraModel(
      id: map['id'] as int?,
      klienId: map['klien_id'] as int,
      tanggalAcara: DateTime.parse(map['tanggal_acara'] as String),
      totalBiaya: map['total_biaya'] as int,
      statusLunas: (map['status_lunas'] as int) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'klien_id': klienId,
      'tanggal_acara': tanggalAcara.toIso8601String(),
      'total_biaya': totalBiaya,
      'status_lunas': statusLunas ? 1 : 0,
    };
  }

  @override
  String toString() {
    return 'AcaraModel(id: $id, klienId: $klienId, tanggalAcara: $tanggalAcara, totalBiaya: $totalBiaya, statusLunas: $statusLunas)';
  }
}
