class PaketVendorDetailModel {
  final int? id;
  final int paketVendorId;
  final int itemId;

  PaketVendorDetailModel({
    this.id,
    required this.paketVendorId,
    required this.itemId,
  });

  factory PaketVendorDetailModel.fromMap(Map<String, dynamic> map) {
    return PaketVendorDetailModel(
      id: map['id'] as int?,
      paketVendorId: map['paket_vendor_id'] as int,
      itemId: map['item_id'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'paket_vendor_id': paketVendorId,
      'item_id': itemId,
    };
  }

  @override
  String toString() {
    return 'PaketVendorDetailModel(id: $id, paketVendorId: $paketVendorId, itemId: $itemId)';
  }
}
