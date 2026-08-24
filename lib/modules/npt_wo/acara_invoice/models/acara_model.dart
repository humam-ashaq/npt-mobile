class AcaraModel {
  final int? id;
  final int klienId;
  final String tanggalAcara;
  final String? waktuAcara;
  final String? tempatAcara;
  final int? masterPaketId;
  final int totalBiaya;
  final bool statusLunas;
  final int? marginWo;
  final String tipeMargin;

  AcaraModel({
    this.id,
    required this.klienId,
    required this.tanggalAcara,
    this.waktuAcara,
    this.tempatAcara,
    this.masterPaketId,
    required this.totalBiaya,
    required this.statusLunas,
    this.marginWo,
    this.tipeMargin = 'nominal',
  });

  bool get isLunas => statusLunas;

  factory AcaraModel.fromMap(Map<String, dynamic> map) {
    return AcaraModel(
      id: map['id'] as int?,
      klienId: map['klien_id'] as int,
      tanggalAcara: map['tanggal_acara'] as String,
      waktuAcara: map['waktu_acara'] as String?,
      tempatAcara: map['tempat_acara'] as String?,
      masterPaketId: map['master_paket_id'] as int?,
      totalBiaya: map['total_biaya'] as int,
      statusLunas: (map['status_lunas'] as int) == 1,
      marginWo: map['margin_wo'] as int?,
      tipeMargin: map['tipe_margin'] as String? ?? 'nominal',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'klien_id': klienId,
      'tanggal_acara': tanggalAcara,
      'waktu_acara': waktuAcara,
      'tempat_acara': tempatAcara,
      'master_paket_id': masterPaketId,
      'total_biaya': totalBiaya,
      'status_lunas': statusLunas ? 1 : 0,
      'margin_wo': marginWo,
      'tipe_margin': tipeMargin,
    };
  }

  @override
  String toString() {
    return 'AcaraModel(id: $id, klienId: $klienId, tanggalAcara: $tanggalAcara, waktuAcara: $waktuAcara, tempatAcara: $tempatAcara, masterPaketId: $masterPaketId, totalBiaya: $totalBiaya, statusLunas: $statusLunas, marginWo: $marginWo, tipeMargin: $tipeMargin)';
  }
}
