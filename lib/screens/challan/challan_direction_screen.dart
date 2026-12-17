import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../gate/gate_pass_list_screen.dart';
import 'challan_category_screen.dart';
import 'challan_list_screen.dart';

class ChallanDirectionScreen extends StatelessWidget {
  const ChallanDirectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Challan')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _Choice(
              icon: Icons.south_west,
              title: 'IN',
              subtitle: 'Receive goods at the gate',
              color: Colors.teal,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChallanCategoryScreen())),
            ),
            const SizedBox(height: 16),
            _Choice(
              icon: Icons.north_east,
              title: 'OUT',
              subtitle: 'Check goods out against a gate pass',
              color: Colors.deepOrange,
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                final navigator = Navigator.of(context);
                await AuthService.refreshProfile();
                if (!await AuthService.can('stock_movements.gate')) {
                  messenger.showSnackBar(const SnackBar(content: Text('Only the gate can check goods out.')));
                  return;
                }
                navigator.push(MaterialPageRoute(builder: (_) => const GatePassListScreen()));
              },
            ),
            const Spacer(),
            OutlinedButton.icon(
              icon: const Icon(Icons.history),
              label: const Text('View Challans'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChallanListScreen())),
            ),
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final Color color;
  final VoidCallback onTap;
  const _Choice({required this.icon, required this.title, required this.subtitle, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 130,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.4), width: 1.5)),
        child: Row(children: [
          CircleAvatar(radius: 32, backgroundColor: color.withOpacity(0.12), child: Icon(icon, size: 34, color: color)),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: color)),
                Text(subtitle, style: const TextStyle(color: Colors.grey)),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}