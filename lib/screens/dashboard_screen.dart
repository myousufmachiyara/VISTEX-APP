import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'challan/challan_direction_screen.dart';
import 'po/po_list_screen.dart';
import 'pdc/pdc_list_screen.dart';
import 'static/static_placeholder_screen.dart';
import 'review/review_list_screen.dart';

class _Module {
  final IconData icon;
  final String label;
  final Color color;
  final WidgetBuilder? builder;
  _Module(this.icon, this.label, this.color, [this.builder]);
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isIncharge = false;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final cached = await AuthService.isIncharge();
    if (mounted) setState(() => _isIncharge = cached);
    await AuthService.refreshProfile(); // pick up category assignments made after login
    final fresh = await AuthService.isIncharge();
    if (mounted && fresh != cached) setState(() => _isIncharge = fresh);
  }

  @override
  Widget build(BuildContext context) {
    final sections = <String, List<_Module>>{
      'Purchase': [
        _Module(Icons.local_shipping, 'Challan', Colors.teal, (_) => const ChallanDirectionScreen()),
        if (_isIncharge) _Module(Icons.fact_check, 'Inspect Challans', Colors.deepOrange, (_) => const ReviewListScreen()),
        _Module(Icons.shopping_cart, 'Purchase Orders', Colors.indigo, (_) => const PoListScreen()),
        _Module(Icons.move_to_inbox, 'Receivings (GRN)', Colors.blueGrey),
        _Module(Icons.assignment_return, 'Returns', Colors.blueGrey),
        _Module(Icons.report_problem, 'Objections', Colors.blueGrey),
      ],
      'Finance': [
        _Module(Icons.receipt_long, 'PDC Cheques', Colors.deepPurple, (_) => const PdcListScreen()),
        _Module(Icons.account_balance_wallet, 'Vouchers', Colors.blueGrey),
      ],
      'Production': [
        _Module(Icons.inventory_2, 'Yarn Issue', Colors.blueGrey),
        _Module(Icons.swap_horiz, 'Stock Movement', Colors.blueGrey),
        _Module(Icons.precision_manufacturing, 'Processing Issue', Colors.blueGrey),
      ],
      'Sales': [
        _Module(Icons.work, 'Jobs / Orders', Colors.blueGrey),
        _Module(Icons.trending_up, 'Forecasts', Colors.blueGrey),
      ],
      'Parties & Catalog': [
        _Module(Icons.people, 'Vendors', Colors.blueGrey),
        _Module(Icons.groups, 'Customers', Colors.blueGrey),
        _Module(Icons.support_agent, 'Brokers', Colors.blueGrey),
        _Module(Icons.place, 'Locations', Colors.blueGrey),
        _Module(Icons.category, 'Products', Colors.blueGrey),
        _Module(Icons.label, 'Categories', Colors.blueGrey),
      ],
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);
              }
            },
          ),
        ],
      ),
      body: FutureBuilder<String>(
        future: AuthService.userName(),
        builder: (context, snapshot) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Welcome, ${snapshot.data ?? ''}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              for (final entry in sections.entries) ...[
                const SizedBox(height: 20),
                Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: entry.value.map((m) => _ModuleTile(module: m)).toList(),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ModuleTile extends StatelessWidget {
  final _Module module;
  const _ModuleTile({required this.module});

  @override
  Widget build(BuildContext context) {
    final active = module.builder != null;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: active ? module.builder! : (_) => StaticPlaceholderScreen(title: module.label),
      )),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? module.color.withOpacity(0.3) : Colors.grey.shade300),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(module.icon, color: active ? module.color : Colors.grey, size: 28),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(module.label, textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: active ? Colors.black87 : Colors.grey)),
            ),
            if (!active) const Text('Coming Soon', style: TextStyle(fontSize: 8, color: Colors.orange)),
          ],
        ),
      ),
    );
  }
}