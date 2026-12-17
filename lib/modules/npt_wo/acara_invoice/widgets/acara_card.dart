import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/utils/date_formatter.dart';
import 'package:npt_mobile/utils/thousand_formatter.dart';

class AcaraCard extends StatelessWidget {
  final Map<String, dynamic> acara;

  const AcaraCard({Key? key, required this.acara}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isLunas = (acara['status_lunas'] as int) == 1;
    final tanggal = DateFormatter.format(acara['tanggal_acara']?.toString());
    final int totalBiaya = (acara['total_biaya'] as num?)?.toInt() ?? 0;
    final int totalDibayar = (acara['total_dibayar'] as num?)?.toInt() ?? 0;
    final int sisa = totalBiaya - totalDibayar;

    final String balanceText;
    final Color balanceColor;
    if (sisa < 0) {
      balanceText =
          'Dibayar: Rp ${ThousandSeparatorFormatter.format(totalDibayar)} (Lebih Rp ${ThousandSeparatorFormatter.format(sisa.abs())})';
      balanceColor = Colors.green.shade700;
    } else if (isLunas) {
      balanceText =
          'Dibayar: Rp ${ThousandSeparatorFormatter.format(totalDibayar)} (Lunas)';
      balanceColor = Colors.green.shade700;
    } else if (totalDibayar > 0) {
      balanceText =
          'Sisa: Rp ${ThousandSeparatorFormatter.format(sisa)} • Dibayar: Rp ${ThousandSeparatorFormatter.format(totalDibayar)}';
      balanceColor = Colors.orange.shade800;
    } else {
      balanceText = 'Sisa: Rp ${ThousandSeparatorFormatter.format(sisa)}';
      balanceColor = Colors.orange.shade800;
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            Get.toNamed('/acara-detail', arguments: acara['id']);
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${acara['nama_pria']} & ${acara['nama_wanita']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isLunas ? Colors.green : Colors.orange,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      child: Text(
                        isLunas ? 'LUNAS' : 'BELUM LUNAS',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Tanggal Acara: $tanggal',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black87,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet,
                      size: 14,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Total Biaya: Rp ${ThousandSeparatorFormatter.format(totalBiaya)}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black87,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.payments_outlined,
                      size: 14,
                      color: balanceColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        balanceText,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: balanceColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
