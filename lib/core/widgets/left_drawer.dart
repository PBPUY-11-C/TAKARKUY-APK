import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';

/// Drawer navigasi bersama: kembali ke halaman awal atau membuka salah satu dari lima modul.
class LeftDrawer extends StatelessWidget {
  const LeftDrawer({super.key});

  static const _modules = <(IconData, String, String)>[
    (Icons.calendar_month_outlined, 'Planner', AppRoutes.planner),
    (Icons.kitchen_outlined, 'Pantry', AppRoutes.pantry),
    (Icons.person_outline, 'Akun', AppRoutes.account),
    (Icons.menu_book_outlined, 'Resep', AppRoutes.resep),
    (Icons.dashboard_outlined, 'Home', AppRoutes.dashboard),
  ];

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: AppColors.green,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'TAKARKUY',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.surface,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Atur Budget & Resep, Kuy!',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.surface.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: const Text('Home'),
            onTap: () {
              Scaffold.of(context).closeDrawer();
              context.go(AppRoutes.home);
            },
          ),
          const Divider(),
          for (final (icon, title, route) in _modules)
            ListTile(
              leading: Icon(icon, color: AppColors.green),
              title: Text(title),
              onTap: () {
                Scaffold.of(context).closeDrawer();
                // Modul utama kini tab shell; go berpindah tab, bukan menumpuk shell baru.
                context.go(route);
              },
            ),
        ],
      ),
    );
  }
}
