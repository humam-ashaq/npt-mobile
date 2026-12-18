class TamuModel {
  final int? id;
  final int acaraId;
  final String namaTamu;
  final DateTime? waktuHadir;

  TamuModel({
    this.id,
    required this.acaraId,
    required this.namaTamu,
    this.waktuHadir,
  });

  factory TamuModel.fromMap(Map<String, dynamic> map) {
    return TamuModel(
      id: map['id'] as int?,
      acaraId: map['acara_id'] as int,
      namaTamu: map['nama_tamu'] as String,
      waktuHadir: map['waktu_hadir'] != null
          ? DateTime.parse(map['waktu_hadir'] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'acara_id': acaraId,
      'nama_tamu': namaTamu,
      'waktu_hadir': waktuHadir?.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'TamuModel(id: $id, acaraId: $acaraId, namaTamu: $namaTamu, waktuHadir: $waktuHadir)';
  }
}
