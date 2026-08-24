import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/core/widgets/app_watermark.dart';

class MainDashboardPage extends StatelessWidget {
  const MainDashboardPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Align(
          alignment: Alignment.centerLeft,
          child: Image.asset('assets/images/logo_npt.png', height: 40),
        ),
        backgroundColor: Colors.grey[50],
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(color: const Color(0xFF0F3D68), height: 2),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              backgroundColor: Colors.grey[200],
              child: const Icon(Icons.person, color: Color(0xFF0F3D68)),
            ),
          ),
        ],
      ),
      body: Container(
        color: Colors.grey[100],
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            _buildModuleCard(
              title: 'Invoice & Keuangan NPT',
              subtitle: 'Kelola acara, invoice, dan pembayaran Klien WPO',
              icon: Icons.receipt_long,
              gradientColors: const [Color(0xFF0F3D68), Color(0xFF1A5276)],
              onTap: () {
                Get.toNamed('/invoice-dashboard');
              },
            ),
            const SizedBox(height: 16),
            _buildModuleCard(
              title: 'Digital Guestbook',
              subtitle: 'Kelola daftar tamu undangan by Kasih Usher',
              icon: Icons.people_outline,
              gradientColors: const [Color(0xFFFFF7E4), Color(0xFFFFEBD2)],
              textColor: const Color(0xFF782E2F),
              iconColor: const Color(0xFF782E2F),
              onTap: () {
                Get.snackbar(
                  'Info',
                  '🚧 Coming Soon!',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: const Color(0xFFFFF7E4),
                  colorText: const Color(0xFF782E2F),
                );
              },
            ),
            const SizedBox(height: 32),
            const AppWatermark(),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> gradientColors,
    required VoidCallback onTap,
    Color textColor = Colors.white,
    Color iconColor = Colors.white,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: gradientColors.last.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 32.0,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: textColor.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 40, color: iconColor),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: textColor.withOpacity(0.8),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  color: textColor.withOpacity(0.7),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
