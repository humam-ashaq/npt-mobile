import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/acara_controller.dart';
import '../utils/date_formatter.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final AcaraController controller = Get.find<AcaraController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard NPT'), centerTitle: true),
      drawer: _buildDrawer(),
      body: Column(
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
                  Expanded(
                    child: _buildSummaryCard(
                      'Total Acara',
                      total.toString(),
                      Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildSummaryCard(
                      'Lunas',
                      lunas.toString(),
                      Colors.green,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildSummaryCard(
                      'Belum Lunas',
                      belum.toString(),
                      Colors.orange,
                    ),
                  ),
                ],
              ),
            );
          }),
          const Divider(),
          Expanded(
            child: Obx(() {
              if (controller.acaraListJoined.isEmpty) {
                return const Center(child: Text('Belum ada data acara.'));
              }
              return ListView.builder(
                padding: const EdgeInsets.all(8.0),
                itemCount: controller.acaraListJoined.length,
                itemBuilder: (context, index) {
                  final acara = controller.acaraListJoined[index];
                  final isLunas = (acara['status_lunas'] as int) == 1;
                  final tanggal = DateFormatter.format(
                    acara['tanggal_acara']?.toString(),
                  );

                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.symmetric(
                      vertical: 8.0,
                      horizontal: 8.0,
                    ),
                    child: InkWell(
                      onTap: () {
                        Get.toNamed('/acara-detail', arguments: acara['id']);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${acara['nama_pria']} & ${acara['nama_wanita']}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isLunas
                                        ? Colors.green.shade100
                                        : Colors.orange.shade100,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    isLunas ? 'Lunas' : 'Belum Lunas',
                                    style: TextStyle(
                                      color: isLunas
                                          ? Colors.green.shade800
                                          : Colors.orange.shade800,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text('Tanggal: $tanggal'),
                            Text('Total Biaya: Rp ${acara['total_biaya']}'),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Get.toNamed('/acara-form'),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSummaryCard(String title, String count, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            count,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Color(0xFF0F3D68)),
            child: Text(
              'NPT ERP Menu',
              style: TextStyle(color: Colors.white, fontSize: 24),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.dashboard),
            title: const Text('Menu Utama'),
            onTap: () {
              Get.back();
              Get.offAllNamed('/main-dashboard');
            },
          ),
          ListTile(
            leading: const Icon(Icons.storage),
            title: const Text('Master Data'),
            onTap: () {
              Get.back();
              Get.toNamed('/master-data');
            },
          ),
        ],
      ),
    );
  }
}
