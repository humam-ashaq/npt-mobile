import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/core/sync/widgets/sync_status_action.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/controllers/acara_controller.dart';
import 'package:npt_mobile/modules/npt_wo/acara_invoice/widgets/acara_card.dart';
import 'package:npt_mobile/modules/npt_wo/widgets/app_drawer.dart';

class DaftarAcaraPage extends StatelessWidget {
  const DaftarAcaraPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final AcaraController controller = Get.find<AcaraController>();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Semua Acara', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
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
      drawer: const AppDrawer(currentRoute: '/daftar-acara'),
      body: Column(
        children: [
          // Search & Filter
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  onChanged: (val) => controller.updateSearchQuery(val),
                  decoration: InputDecoration(
                    hintText: 'Cari nama klien atau tanggal...',
                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF0F3D68)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                  ),
                ),
                const SizedBox(height: 12),
                Obx(() => Row(
                  children: [
                    _buildFilterChip(controller, 'Semua'),
                    const SizedBox(width: 8),
                    _buildFilterChip(controller, 'Lunas'),
                    const SizedBox(width: 8),
                    _buildFilterChip(controller, 'Belum Lunas'),
                  ],
                )),
              ],
            ),
          ),
          
          // List
          Expanded(
            child: Obx(() {
              final list = controller.paginatedAcaraList;
              if (list.isEmpty) {
                return const Center(child: Text('Data tidak ditemukan.'));
              }
              return ListView.builder(
                padding: const EdgeInsets.all(8.0),
                itemCount: list.length,
                itemBuilder: (context, index) {
                  return AcaraCard(acara: list[index]);
                },
              );
            }),
          ),
          
          // Pagination Controls
          Container(
            padding: const EdgeInsets.only(right: 80.0, left: 16.0, top: 8.0, bottom: 8.0),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, -2))
              ],
            ),
            child: Obx(() => Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: controller.currentPage.value > 1 ? controller.prevPage : null,
                  color: const Color(0xFF0F3D68),
                ),
                Text(
                  'Halaman ${controller.currentPage.value} dari ${controller.totalPages}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: controller.currentPage.value < controller.totalPages ? controller.nextPage : null,
                  color: const Color(0xFF0F3D68),
                ),
              ],
            )),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Get.toNamed('/acara-form'),
        backgroundColor: const Color(0xFF0F3D68),
        child: const Icon(Icons.add, color: Color(0xFFEAC775)),
      ),
    );
  }

  Widget _buildFilterChip(AcaraController controller, String label) {
    final isSelected = controller.filterStatus.value == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          controller.updateFilterStatus(label);
        }
      },
      selectedColor: const Color(0xFF0F3D68),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black87,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      backgroundColor: Colors.grey.shade200,
    );
  }
}
