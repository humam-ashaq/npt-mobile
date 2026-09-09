class UsherAcaraModel {
  final int? id;
  final String namaKlien;
  final String tanggal;
  final String tempat;
  final bool statusPdf;

  UsherAcaraModel({
    this.id,
    required this.namaKlien,
    required this.tanggal,
    required this.tempat,
    required this.statusPdf,
  });

  factory UsherAcaraModel.fromMap(Map<String, dynamic> map) {
    return UsherAcaraModel(
      id: map['id'] as int?,
      namaKlien: map['nama_klien'] as String,
      tanggal: map['tanggal'] as String,
      tempat: map['tempat'] as String,
      statusPdf: (map['status_pdf'] as int) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama_klien': namaKlien,
      'tanggal': tanggal,
      'tempat': tempat,
      'status_pdf': statusPdf ? 1 : 0,
    };
  }

  @override
  String toString() {
    return 'UsherAcaraModel(id: $id, namaKlien: $namaKlien, tanggal: $tanggal, tempat: $tempat, statusPdf: $statusPdf)';
  }
}
