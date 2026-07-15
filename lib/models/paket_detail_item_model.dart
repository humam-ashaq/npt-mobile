class PaketDetailItemModel {
  final int? id;
  final int paketId;
  final int itemId;

  PaketDetailItemModel({
    this.id,
    required this.paketId,
    required this.itemId,
  });

  factory PaketDetailItemModel.fromMap(Map<String, dynamic> map) {
    return PaketDetailItemModel(
      id: map['id'] as int?,
      paketId: map['paket_id'] as int,
      itemId: map['item_id'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'paket_id': paketId,
      'item_id': itemId,
    };
  }

  @override
  String toString() {
    return 'PaketDetailItemModel(id: $id, paketId: $paketId, itemId: $itemId)';
  }
}
