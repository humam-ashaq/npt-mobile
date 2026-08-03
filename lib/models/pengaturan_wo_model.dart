class PengaturanWoModel {
  final int id;
  final String bankName;
  final String bankAccountNumber;
  final String bankAccountName;
  final String syaratKetentuan;
  final String kalimatTerimakasih;

  PengaturanWoModel({
    this.id = 1,
    required this.bankName,
    required this.bankAccountNumber,
    required this.bankAccountName,
    required this.syaratKetentuan,
    required this.kalimatTerimakasih,
  });

  factory PengaturanWoModel.fromMap(Map<String, dynamic> map) {
    return PengaturanWoModel(
      id: map['id'] as int? ?? 1,
      bankName: map['bank_name'] as String? ?? '',
      bankAccountNumber: map['bank_account_number'] as String? ?? '',
      bankAccountName: map['bank_account_name'] as String? ?? '',
      syaratKetentuan: map['syarat_ketentuan'] as String? ?? '',
      kalimatTerimakasih: map['kalimat_terimakasih'] as String? ?? 'Terima kasih telah mempercayakan momen bahagia Anda bersama Nikahan Project Tegal.',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bank_name': bankName,
      'bank_account_number': bankAccountNumber,
      'bank_account_name': bankAccountName,
      'syarat_ketentuan': syaratKetentuan,
      'kalimat_terimakasih': kalimatTerimakasih,
    };
  }

  @override
  String toString() {
    return 'PengaturanWoModel(id: $id, bankName: $bankName, bankAccountNumber: $bankAccountNumber, bankAccountName: $bankAccountName, syaratKetentuan: $syaratKetentuan, kalimatTerimakasih: $kalimatTerimakasih)';
  }
}
