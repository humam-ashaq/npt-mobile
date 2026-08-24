import 'package:npt_mobile/modules/npt_wo/master_data/models/paket_vendor_model.dart';
import 'package:npt_mobile/modules/npt_wo/master_data/models/item_model.dart';

class PaketModel {
  final int? id;
  final String namaPaket;
  final int hargaPaket;
  List<PaketVendorModel>? includedPaketVendors;
  List<ItemModel>? includedItems;

  PaketModel({
    this.id,
    required this.namaPaket,
    required this.hargaPaket,
  });

  factory PaketModel.fromMap(Map<String, dynamic> map) {
    return PaketModel(
      id: map['id'] as int?,
      namaPaket: map['nama_paket'] as String,
      hargaPaket: map['harga_paket'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama_paket': namaPaket,
      'harga_paket': hargaPaket,
    };
  }

  @override
  String toString() {
    return 'PaketModel(id: $id, namaPaket: $namaPaket, hargaPaket: $hargaPaket)';
  }
}
