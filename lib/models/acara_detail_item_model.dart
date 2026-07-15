class AcaraDetailItemModel {
  final int? id;
  final int acaraId;
  final int itemId;
  final int hargaDeal;

  AcaraDetailItemModel({
    this.id,
    required this.acaraId,
    required this.itemId,
    required this.hargaDeal,
  });

  factory AcaraDetailItemModel.fromMap(Map<String, dynamic> map) {
    return AcaraDetailItemModel(
      id: map['id'] as int?,
      acaraId: map['acara_id'] as int,
      itemId: map['item_id'] as int,
      hargaDeal: map['harga_deal'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'acara_id': acaraId,
      'item_id': itemId,
      'harga_deal': hargaDeal,
    };
  }

  @override
  String toString() {
    return 'AcaraDetailItemModel(id: $id, acaraId: $acaraId, itemId: $itemId, hargaDeal: $hargaDeal)';
  }
}
