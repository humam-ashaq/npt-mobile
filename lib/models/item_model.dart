class ItemModel {
  final int? id;
  final int vendorId;
  final String namaItem;
  final int hargaDasar;
  final int hargaCollab;
  final int hargaPublish;

  ItemModel({
    this.id,
    required this.vendorId,
    required this.namaItem,
    required this.hargaDasar,
    required this.hargaCollab,
    required this.hargaPublish,
  });

  factory ItemModel.fromMap(Map<String, dynamic> map) {
    return ItemModel(
      id: map['id'] as int?,
      vendorId: map['vendor_id'] as int,
      namaItem: map['nama_item'] as String,
      hargaDasar: map['harga_dasar'] as int,
      hargaCollab: map['harga_collab'] as int,
      hargaPublish: map['harga_publish'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'vendor_id': vendorId,
      'nama_item': namaItem,
      'harga_dasar': hargaDasar,
      'harga_collab': hargaCollab,
      'harga_publish': hargaPublish,
    };
  }

  @override
  String toString() {
    return 'ItemModel(id: $id, vendorId: $vendorId, namaItem: $namaItem, hargaDasar: $hargaDasar, hargaCollab: $hargaCollab, hargaPublish: $hargaPublish)';
  }
}
