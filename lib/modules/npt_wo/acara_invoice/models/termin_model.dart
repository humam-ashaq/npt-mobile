class TerminModel {
  final int? id;
  final int acaraId;
  final int nominal;
  final DateTime tanggalBayar;
  final String keterangan;

  TerminModel({
    this.id,
    required this.acaraId,
    required this.nominal,
    required this.tanggalBayar,
    required this.keterangan,
  });

  factory TerminModel.fromMap(Map<String, dynamic> map) {
    return TerminModel(
      id: map['id'] as int?,
      acaraId: map['acara_id'] as int,
      nominal: map['nominal'] as int,
      tanggalBayar: DateTime.parse(map['tanggal_bayar'] as String),
      keterangan: map['keterangan'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'acara_id': acaraId,
      'nominal': nominal,
      'tanggal_bayar': tanggalBayar.toIso8601String(),
      'keterangan': keterangan,
    };
  }

  @override
  String toString() {
    return 'TerminModel(id: $id, acaraId: $acaraId, nominal: $nominal, tanggalBayar: $tanggalBayar, keterangan: $keterangan)';
  }
}
