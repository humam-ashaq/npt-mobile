import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AppDrawer extends StatelessWidget {
  final String currentRoute;

  const AppDrawer({Key? key, required this.currentRoute}) : super(key: key);

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String route,
  }) {
    final bool isActive = currentRoute == route;
    final titleStyle = TextStyle(
      fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
      color: Colors.black87,
      fontSize: 15,
    );
    final iconColor = const Color(0xFF0F3D68);
    final activeBgColor = const Color(0xFF0F3D68).withOpacity(0.08);
    final splash = Colors.grey.shade200;

    return Container(
      color: isActive ? activeBgColor : Colors.transparent,
      child: ListTile(
        leading: Icon(icon, color: iconColor),
        title: Text(title, style: titleStyle),
        splashColor: splash,
        onTap: () {
          if (!isActive) {
            Get.back(); // Close drawer
            if (route == '/main-dashboard') {
              Get.offAllNamed(route);
            } else {
              Get.offNamed(route);
            }
          } else {
            Get.back(); // Just close drawer
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                DrawerHeader(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      bottom: BorderSide(color: Colors.grey.shade200, width: 1),
                    ),
                  ),
                  child: Center(
                    child: Image.asset(
                      'assets/images/logo_npt.png',
                      height: 60,
                    ),
                  ),
                ),

                _buildMenuItem(
                  icon: Icons.dashboard,
                  title: 'Dashboard Invoice',
                  route: '/invoice-dashboard',
                ),
                _buildMenuItem(
                  icon: Icons.event,
                  title: 'Semua Acara',
                  route: '/daftar-acara',
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    'MASTER DATA',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.people,
                  title: 'Klien',
                  route: '/master-klien',
                ),
                _buildMenuItem(
                  icon: Icons.storefront,
                  title: 'Vendor',
                  route: '/master-vendor',
                ),
                _buildMenuItem(
                  icon: Icons.inventory_2,
                  title: 'Item',
                  route: '/master-item',
                ),
                _buildMenuItem(
                  icon: Icons.storefront_rounded,
                  title: 'Paket Vendor',
                  route: '/master-paket-vendor',
                ),
                _buildMenuItem(
                  icon: Icons.card_giftcard,
                  title: 'Paket WO',
                  route: '/master-paket-wo',
                ),
                const SizedBox(height: 8),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    'PENGATURAN',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                _buildMenuItem(
                  icon: Icons.settings,
                  title: 'Profil WO',
                  route: '/master-profil-wo',
                ),
              ],
            ),
          ),
          SafeArea(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Colors.grey.shade200, width: 1),
                ),
              ),
              padding: const EdgeInsets.symmetric(
                vertical: 8.0,
                horizontal: 8.0,
              ),
              child: Column(
                children: [
                  const Text(
                    'NPT Mobile v1.0.0',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '© 2026 Nikahan Project Tegal',
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
