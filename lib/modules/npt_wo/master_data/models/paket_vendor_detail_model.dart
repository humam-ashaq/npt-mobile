class PaketVendorDetailModel {
  final int? id;
  final int paketVendorId;
  final int itemId;
  final int kuantitas;
  final String? satuan;

  PaketVendorDetailModel({
    this.id,
    required this.paketVendorId,
    required this.itemId,
    this.kuantitas = 1,
    this.satuan,
  });

  factory PaketVendorDetailModel.fromMap(Map<String, dynamic> map) {
    return PaketVendorDetailModel(
      id: map['id'] as int?,
      paketVendorId: map['paket_vendor_id'] as int,
      itemId: map['item_id'] as int,
      kuantitas: map['kuantitas'] as int? ?? 1,
      satuan: map['satuan'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'paket_vendor_id': paketVendorId,
      'item_id': itemId,
      'kuantitas': kuantitas,
      'satuan': satuan,
    };
  }

  @override
  String toString() {
    return 'PaketVendorDetailModel(id: $id, paketVendorId: $paketVendorId, itemId: $itemId, kuantitas: $kuantitas, satuan: $satuan)';
  }
}
