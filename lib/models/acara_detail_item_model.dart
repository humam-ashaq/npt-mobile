class AcaraDetailItemModel {
  final int? id;
  final int acaraId;
  final int? itemId;
  final int hargaDeal;
  final int hargaCollab;
  final int hargaPublish;
  final int? paketVendorRefId;
  final bool isPaketParent;

  AcaraDetailItemModel({
    this.id,
    required this.acaraId,
    this.itemId,
    required this.hargaDeal,
    required this.hargaCollab,
    required this.hargaPublish,
    this.paketVendorRefId,
    this.isPaketParent = false,
  });

  factory AcaraDetailItemModel.fromMap(Map<String, dynamic> map) {
    return AcaraDetailItemModel(
      id: map['id'] as int?,
      acaraId: map['acara_id'] as int,
      itemId: map['item_id'] as int?,
      hargaDeal: map['harga_deal'] as int,
      hargaCollab: map['harga_collab'] as int,
      hargaPublish: map['harga_publish'] as int,
      paketVendorRefId: map['paket_vendor_ref_id'] as int?,
      isPaketParent: (map['is_paket_parent'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'acara_id': acaraId,
      'item_id': itemId,
      'harga_deal': hargaDeal,
      'harga_collab': hargaCollab,
      'harga_publish': hargaPublish,
      'paket_vendor_ref_id': paketVendorRefId,
      'is_paket_parent': isPaketParent ? 1 : 0,
    };
  }

  @override
  String toString() {
    return 'AcaraDetailItemModel(id: $id, acaraId: $acaraId, itemId: $itemId, hargaDeal: $hargaDeal, hargaCollab: $hargaCollab, hargaPublish: $hargaPublish, paketVendorRefId: $paketVendorRefId, isPaketParent: $isPaketParent)';
  }
}
