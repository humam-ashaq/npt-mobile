class KlienModel {
  final int? id;
  final String namaPria;
  final String namaWanita;
  final String kontak;
  final String? alamat;

  KlienModel({
    this.id,
    required this.namaPria,
    required this.namaWanita,
    required this.kontak,
    this.alamat,
  });

  String get displayName {
    if (namaPria.isNotEmpty && namaWanita.isNotEmpty) return '$namaPria & $namaWanita';
    if (namaPria.isNotEmpty) return namaPria;
    if (namaWanita.isNotEmpty) return namaWanita;
    return 'Tanpa Nama';
  }

  factory KlienModel.fromMap(Map<String, dynamic> map) {
    return KlienModel(
      id: map['id'] as int?,
      namaPria: map['nama_pria'] as String,
      namaWanita: map['nama_wanita'] as String,
      kontak: map['kontak'] as String,
      alamat: map['alamat'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama_pria': namaPria,
      'nama_wanita': namaWanita,
      'kontak': kontak,
      'alamat': alamat,
    };
  }

  @override
  String toString() {
    return 'KlienModel(id: $id, namaPria: $namaPria, namaWanita: $namaWanita, kontak: $kontak, alamat: $alamat)';
  }
}
