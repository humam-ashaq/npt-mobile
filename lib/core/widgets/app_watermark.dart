import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AppWatermark extends StatelessWidget {
  const AppWatermark({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        final version = snapshot.data?.version ?? '0.0.0';

        return Column(
          children: [
            Text(
              'NPT Mobile v$version',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 4),
            Text(
              '© 2026 Nikahan Project Tegal',
              style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
            ),
          ],
        );
      },
    );
  }
}
