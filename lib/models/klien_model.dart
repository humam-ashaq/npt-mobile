class KlienModel {
  final int? id;
  final String namaPria;
  final String namaWanita;
  final String kontak;

  KlienModel({
    this.id,
    required this.namaPria,
    required this.namaWanita,
    required this.kontak,
  });

  String get displayName => '$namaPria & $namaWanita';

  factory KlienModel.fromMap(Map<String, dynamic> map) {
    return KlienModel(
      id: map['id'] as int?,
      namaPria: map['nama_pria'] as String,
      namaWanita: map['nama_wanita'] as String,
      kontak: map['kontak'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama_pria': namaPria,
      'nama_wanita': namaWanita,
      'kontak': kontak,
    };
  }

  @override
  String toString() {
    return 'KlienModel(id: $id, namaPria: $namaPria, namaWanita: $namaWanita, kontak: $kontak)';
  }
}
