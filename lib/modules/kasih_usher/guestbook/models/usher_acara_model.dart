class UsherAcaraModel {
  final int? id;
  final String namaKlien;
  final String tanggal;
  final String tempat;
  final bool statusPdf;
  final bool usePhoto;

  UsherAcaraModel({
    this.id,
    required this.namaKlien,
    required this.tanggal,
    required this.tempat,
    required this.statusPdf,
    this.usePhoto = true,
  });

  factory UsherAcaraModel.fromMap(Map<String, dynamic> map) {
    return UsherAcaraModel(
      id: map['id'] as int?,
      namaKlien: map['nama_klien'] as String,
      tanggal: map['tanggal'] as String,
      tempat: map['tempat'] as String,
      statusPdf: (map['status_pdf'] as int) == 1,
      usePhoto: map['use_photo'] == null ? true : (map['use_photo'] as int) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama_klien': namaKlien,
      'tanggal': tanggal,
      'tempat': tempat,
      'status_pdf': statusPdf ? 1 : 0,
      'use_photo': usePhoto ? 1 : 0,
    };
  }

  UsherAcaraModel copyWith({
    int? id,
    String? namaKlien,
    String? tanggal,
    String? tempat,
    bool? statusPdf,
    bool? usePhoto,
  }) {
    return UsherAcaraModel(
      id: id ?? this.id,
      namaKlien: namaKlien ?? this.namaKlien,
      tanggal: tanggal ?? this.tanggal,
      tempat: tempat ?? this.tempat,
      statusPdf: statusPdf ?? this.statusPdf,
      usePhoto: usePhoto ?? this.usePhoto,
    );
  }

  @override
  String toString() {
    return 'UsherAcaraModel(id: $id, namaKlien: $namaKlien, tanggal: $tanggal, tempat: $tempat, statusPdf: $statusPdf, usePhoto: $usePhoto)';
  }
}
