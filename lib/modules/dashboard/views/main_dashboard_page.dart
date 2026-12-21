import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:npt_mobile/core/sync/widgets/sync_status_action.dart';
import 'package:npt_mobile/core/widgets/app_watermark.dart';
import 'package:npt_mobile/modules/app_update/controllers/app_update_controller.dart';
import 'package:npt_mobile/modules/kalender_event/controllers/kalender_event_controller.dart';

class MainDashboardPage extends StatefulWidget {
  const MainDashboardPage({Key? key}) : super(key: key);

  @override
  State<MainDashboardPage> createState() => _MainDashboardPageState();
}

class _MainDashboardPageState extends State<MainDashboardPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<AppUpdateController>()) {
        unawaited(Get.find<AppUpdateController>().runStartupTasks());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final kalenderCtrl = KalenderEventController.ensureRegistered();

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
          const SyncStatusAction(),
          const SizedBox(width: 4),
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
              onTap: () async {
                await Get.toNamed('/invoice-dashboard');
                await kalenderCtrl.refreshJobs();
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
              onTap: () async {
                await Get.toNamed('/usher-acara');
                await kalenderCtrl.refreshJobs();
              },
            ),
            const SizedBox(height: 14),
            _buildCompactCalendarCard(
              controller: kalenderCtrl,
              onTap: () async {
                await Get.toNamed('/kalender-event');
                await kalenderCtrl.refreshJobs();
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

  Widget _buildCompactCalendarCard({
    required KalenderEventController controller,
    required VoidCallback onTap,
  }) {
    const Color navy = Color(0xFF0F3D68);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: navy.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 14.0,
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8EFF7),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.calendar_month_rounded,
                    size: 22,
                    color: navy,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Kalender Event',
                        style: TextStyle(
                          color: navy,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Obx(
                        () => Text(
                          controller.homeSummaryText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.grey.shade500,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
