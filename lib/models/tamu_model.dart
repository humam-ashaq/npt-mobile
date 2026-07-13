class TamuModel {
  final int? id;
  final int acaraId;
  final String namaTamu;
  final DateTime waktuKehadiran;

  TamuModel({
    this.id,
    required this.acaraId,
    required this.namaTamu,
    required this.waktuKehadiran,
  });

  factory TamuModel.fromMap(Map<String, dynamic> map) {
    return TamuModel(
      id: map['id'] as int?,
      acaraId: map['acara_id'] as int,
      namaTamu: map['nama_tamu'] as String,
      waktuKehadiran: DateTime.parse(map['waktu_kehadiran'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'acara_id': acaraId,
      'nama_tamu': namaTamu,
      'waktu_kehadiran': waktuKehadiran.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'TamuModel(id: $id, acaraId: $acaraId, namaTamu: $namaTamu, waktuKehadiran: $waktuKehadiran)';
  }
}
