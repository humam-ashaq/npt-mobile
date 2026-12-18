import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/core/sync/widgets/sync_status_action.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/controllers/acara_controller.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/widgets/acara_card.dart';
import 'package:npt_mobile/modules/npt_wo/widgets/app_drawer.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AcaraController controller = Get.find<AcaraController>();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Invoice NPT',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.grey[50],
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F3D68)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(color: const Color(0xFF0F3D68), height: 2),
        ),
        actions: const [
          SyncStatusAction(),
          SizedBox(width: 6),
        ],
      ),
      drawer: const AppDrawer(currentRoute: '/invoice-dashboard'),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Obx(() {
              int total = controller.acaraListJoined.length;
              int lunas = controller.acaraListJoined
                  .where((a) => (a['status_lunas'] as int) == 1)
                  .length;
              int belum = total - lunas;

              return Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Flexible(
                      fit: FlexFit.tight,
                      child: _buildSummaryCard(
                        'Total Acara',
                        total.toString(),
                        Colors.blue,
                        Icons.event_note,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      fit: FlexFit.tight,
                      child: _buildSummaryCard(
                        'Lunas',
                        lunas.toString(),
                        Colors.green,
                        Icons.check_circle_outline,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      fit: FlexFit.tight,
                      child: _buildSummaryCard(
                        'Belum Lunas',
                        belum.toString(),
                        Colors.orange,
                        Icons.pending_actions,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const Divider(),
            Obx(() {
              if (controller.acaraListJoined.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Center(child: Text('Belum ada data acara.')),
                );
              }
              final upcomingList = controller.top3UpcomingAcara;
              return Column(
                children: [
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(8.0),
                    itemCount: upcomingList.length,
                    itemBuilder: (context, index) {
                      return AcaraCard(acara: upcomingList[index]);
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8.0,
                      horizontal: 16.0,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => Get.toNamed('/daftar-acara'),
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Lihat Semua Acara'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0F3D68),
                          side: const BorderSide(color: Color(0xFF0F3D68)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 80),
                ],
              );
            }),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Get.toNamed('/acara-form'),
        backgroundColor: const Color(0xFF0F3D68),
        child: const Icon(Icons.add, color: Color(0xFFEAC775)),
      ),
    );
  }

  Widget _buildSummaryCard(
    String title,
    String count,
    Color color,
    IconData iconData,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(iconData, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  title,
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.grey[800],
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              count,
              maxLines: 1,
              style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
