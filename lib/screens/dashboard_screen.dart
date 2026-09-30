import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'challan/challan_list_screen.dart';
import 'po/po_list_screen.dart';
import 'pdc/pdc_list_screen.dart';
import 'static/static_placeholder_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  static const _activeModules = [
    {'icon': Icons.local_shipping, 'label': 'Challan', 'color': Colors.teal},
    {'icon': Icons.shopping_cart, 'label': 'Purchase Orders', 'color': Colors.indigo},
    {'icon': Icons.receipt_long, 'label': 'PDC Cheques', 'color': Colors.deepPurple},
  ];

  static const _staticModules = [
    {'icon': Icons.inventory_2, 'label': 'Yarn Issue'},
    {'icon': Icons.swap_horiz, 'label': 'Stock Movement'},
    {'icon': Icons.precision_manufacturing, 'label': 'Processing Issue'},
    {'icon': Icons.work, 'label': 'Jobs'},
    {'icon': Icons.trending_up, 'label': 'Forecasts'},
    {'icon': Icons.account_balance_wallet, 'label': 'Vouchers'},
    {'icon': Icons.people, 'label': 'Vendors'},
    {'icon': Icons.groups, 'label': 'Customers'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);
              }
            },
          ),
        ],
      ),
      body: FutureBuilder<String>(
        future: AuthService.userName(),
        builder: (context, snapshot) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Welcome, ${snapshot.data ?? ''}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 20),
                const Text('Active Modules', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: _activeModules.map((m) => _ModuleTile(
                    icon: m['icon'] as IconData,
                    label: m['label'] as String,
                    color: m['color'] as Color,
                    active: true,
                    onTap: () => _navigate(context, m['label'] as String),
                  )).toList(),
                ),
                const SizedBox(height: 24),
                const Text('Other Modules', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: _staticModules.map((m) => _ModuleTile(
                    icon: m['icon'] as IconData,
                    label: m['label'] as String,
                    color: Colors.grey,
                    active: false,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => StaticPlaceholderScreen(title: m['label'] as String))),
                  )).toList(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _navigate(BuildContext context, String label) {
    Widget screen;
    switch (label) {
      case 'Challan':
        screen = const ChallanListScreen();
        break;
      case 'Purchase Orders':
        screen = const PoListScreen();
        break;
      case 'PDC Cheques':
        screen = const PdcListScreen();
        break;
      default:
        screen = StaticPlaceholderScreen(title: label);
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }
}

class _ModuleTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool active;
  final VoidCallback onTap;

  const _ModuleTile({required this.icon, required this.label, required this.color, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? color.withOpacity(0.3) : Colors.grey.shade300),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: active ? color : Colors.grey, size: 28),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(label, textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: active ? Colors.black87 : Colors.grey)),
            ),
            if (!active)
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Text('Coming Soon', style: TextStyle(fontSize: 8, color: Colors.orange)),
              ),
          ],
        ),
      ),
    );
  }
}