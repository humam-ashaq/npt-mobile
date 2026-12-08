class UsherTamuModel {
  final int? id;
  final int idAcara;
  final String nama;
  final int rombongan;
  final String? fotoPath;
  final bool isHadir;
  final DateTime? waktuKehadiran;
  final String guestCategory; // 'Reguler', 'VIP', 'Nitip'

  UsherTamuModel({
    this.id,
    required this.idAcara,
    required this.nama,
    this.rombongan = 1,
    this.fotoPath,
    required this.isHadir,
    this.waktuKehadiran,
    this.guestCategory = 'Reguler',
  });

  factory UsherTamuModel.fromMap(Map<String, dynamic> map) {
    return UsherTamuModel(
      id: map['id'] as int?,
      idAcara: map['id_acara'] as int,
      nama: map['nama'] as String,
      rombongan: map['rombongan'] as int? ?? 1,
      fotoPath: map['foto_path'] as String?,
      isHadir: (map['is_hadir'] as int) == 1,
      waktuKehadiran: map['waktu_kehadiran'] != null
          ? DateTime.parse(map['waktu_kehadiran'] as String)
          : null,
      guestCategory: (map['guest_category'] as String?)?.isNotEmpty == true
          ? map['guest_category'] as String
          : 'Reguler',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'id_acara': idAcara,
      'nama': nama,
      'rombongan': rombongan,
      'foto_path': fotoPath,
      'is_hadir': isHadir ? 1 : 0,
      'waktu_kehadiran': waktuKehadiran?.toIso8601String(),
      'guest_category': guestCategory,
    };
  }

  UsherTamuModel copyWith({
    int? id,
    int? idAcara,
    String? nama,
    int? rombongan,
    String? fotoPath,
    bool? isHadir,
    DateTime? waktuKehadiran,
    String? guestCategory,
  }) {
    return UsherTamuModel(
      id: id ?? this.id,
      idAcara: idAcara ?? this.idAcara,
      nama: nama ?? this.nama,
      rombongan: rombongan ?? this.rombongan,
      fotoPath: fotoPath ?? this.fotoPath,
      isHadir: isHadir ?? this.isHadir,
      waktuKehadiran: waktuKehadiran ?? this.waktuKehadiran,
      guestCategory: guestCategory ?? this.guestCategory,
    );
  }

  @override
  String toString() {
    return 'UsherTamuModel(id: $id, idAcara: $idAcara, nama: $nama, rombongan: $rombongan, fotoPath: $fotoPath, isHadir: $isHadir, waktuKehadiran: $waktuKehadiran, guestCategory: $guestCategory)';
  }
}
