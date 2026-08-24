import 'package:npt_mobile/modules/npt_wo/master_data/models/item_model.dart';

class PaketVendorModel {
  final int? id;
  final int vendorId;
  final String namaPaketVendor;
  final int hargaCollab;
  final int hargaPublish;
  List<ItemModel>? items;

  PaketVendorModel({
    this.id,
    required this.vendorId,
    required this.namaPaketVendor,
    required this.hargaCollab,
    required this.hargaPublish,
  });

  factory PaketVendorModel.fromMap(Map<String, dynamic> map) {
    return PaketVendorModel(
      id: map['id'] as int?,
      vendorId: map['vendor_id'] as int,
      namaPaketVendor: map['nama_paket_vendor'] as String,
      hargaCollab: map['harga_collab'] as int,
      hargaPublish: map['harga_publish'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'vendor_id': vendorId,
      'nama_paket_vendor': namaPaketVendor,
      'harga_collab': hargaCollab,
      'harga_publish': hargaPublish,
    };
  }

  @override
  String toString() {
    return 'PaketVendorModel(id: $id, vendorId: $vendorId, namaPaketVendor: $namaPaketVendor, hargaCollab: $hargaCollab, hargaPublish: $hargaPublish)';
  }
}
