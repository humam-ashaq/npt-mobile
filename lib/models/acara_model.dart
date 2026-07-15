class AcaraModel {
  final int? id;
  final int klienId;
  final String tanggalAcara;
  final String? tempatAcara;
  final int? masterPaketId;
  final int totalBiaya;
  final bool statusLunas;

  AcaraModel({
    this.id,
    required this.klienId,
    required this.tanggalAcara,
    this.tempatAcara,
    this.masterPaketId,
    required this.totalBiaya,
    required this.statusLunas,
  });

  bool get isLunas => statusLunas;

  factory AcaraModel.fromMap(Map<String, dynamic> map) {
    return AcaraModel(
      id: map['id'] as int?,
      klienId: map['klien_id'] as int,
      tanggalAcara: map['tanggal_acara'] as String,
      tempatAcara: map['tempat_acara'] as String?,
      masterPaketId: map['master_paket_id'] as int?,
      totalBiaya: map['total_biaya'] as int,
      statusLunas: (map['status_lunas'] as int) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'klien_id': klienId,
      'tanggal_acara': tanggalAcara,
      'tempat_acara': tempatAcara,
      'master_paket_id': masterPaketId,
      'total_biaya': totalBiaya,
      'status_lunas': statusLunas ? 1 : 0,
    };
  }

  @override
  String toString() {
    return 'AcaraModel(id: $id, klienId: $klienId, tanggalAcara: $tanggalAcara, tempatAcara: $tempatAcara, masterPaketId: $masterPaketId, totalBiaya: $totalBiaya, statusLunas: $statusLunas)';
  }
}
