class InvoiceModel {
  final int? id;
  final String namaPengantin;
  final DateTime tanggalAcara;
  final int paketId;
  final int totalBiaya;
  final int nominalDp;
  final int sisaTagihan;
  final String statusPembayaran;

  InvoiceModel({
    this.id,
    required this.namaPengantin,
    required this.tanggalAcara,
    required this.paketId,
    required this.totalBiaya,
    required this.nominalDp,
    required this.sisaTagihan,
    required this.statusPembayaran,
  });

  bool get isLunas => statusPembayaran == 'lunas';

  factory InvoiceModel.fromMap(Map<String, dynamic> map) {
    return InvoiceModel(
      id: map['id'] as int?,
      namaPengantin: map['nama_pengantin'] as String,
      tanggalAcara: DateTime.parse(map['tanggal_acara'] as String),
      paketId: map['paket_id'] as int,
      totalBiaya: map['total_biaya'] as int,
      nominalDp: map['nominal_dp'] as int,
      sisaTagihan: map['sisa_tagihan'] as int,
      statusPembayaran: map['status_pembayaran'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama_pengantin': namaPengantin,
      'tanggal_acara': tanggalAcara.toIso8601String(),
      'paket_id': paketId,
      'total_biaya': totalBiaya,
      'nominal_dp': nominalDp,
      'sisa_tagihan': sisaTagihan,
      'status_pembayaran': statusPembayaran,
    };
  }

  @override
  String toString() {
    return 'InvoiceModel(id: $id, namaPengantin: $namaPengantin, tanggalAcara: $tanggalAcara, paketId: $paketId, totalBiaya: $totalBiaya, nominalDp: $nominalDp, sisaTagihan: $sisaTagihan, statusPembayaran: $statusPembayaran)';
  }
}
