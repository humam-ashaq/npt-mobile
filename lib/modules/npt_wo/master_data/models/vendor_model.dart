class VendorModel {
  final int? id;
  final String namaVendor;
  final String kategori;

  VendorModel({
    this.id,
    required this.namaVendor,
    required this.kategori,
  });

  factory VendorModel.fromMap(Map<String, dynamic> map) {
    return VendorModel(
      id: map['id'] as int?,
      namaVendor: map['nama_vendor'] as String,
      kategori: map['kategori'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama_vendor': namaVendor,
      'kategori': kategori,
    };
  }

  @override
  String toString() {
    return 'VendorModel(id: $id, namaVendor: $namaVendor, kategori: $kategori)';
  }
}
