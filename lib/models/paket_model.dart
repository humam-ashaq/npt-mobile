class PaketModel {
  final int? id;
  final String namaPaket;
  final int hargaDasar;
  final String deskripsi;

  PaketModel({
    this.id,
    required this.namaPaket,
    required this.hargaDasar,
    required this.deskripsi,
  });

  factory PaketModel.fromMap(Map<String, dynamic> map) {
    return PaketModel(
      id: map['id'] as int?,
      namaPaket: map['nama_paket'] as String,
      hargaDasar: map['harga_dasar'] as int,
      deskripsi: map['deskripsi'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama_paket': namaPaket,
      'harga_dasar': hargaDasar,
      'deskripsi': deskripsi,
    };
  }

  @override
  String toString() {
    return 'PaketModel(id: $id, namaPaket: $namaPaket, hargaDasar: $hargaDasar, deskripsi: $deskripsi)';
  }
}
