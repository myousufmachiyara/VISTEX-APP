import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/mobile_service.dart';
import 'login_screen.dart';
import 'challan/challan_direction_screen.dart';
import 'review/review_list_screen.dart';
import 'm/m_widgets.dart';
import 'm/module_list_screen.dart';
import 'm/reports_screen.dart';
import 'm/record_screen.dart';

/// Home: the modules this user may open, grouped like the web sidebar (the server decides, by permission).
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isIncharge = false;
  List _groups = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    await AuthService.refreshProfile(); // pick up role / category changes made after login
    final incharge = await AuthService.isIncharge();
    try {
      final m = await MobileService.menu();
      _groups = (m['groups'] as List?) ?? [];
    } catch (e) {
      _error = e.toString();
    }
    if (mounted) {
      setState(() {
        _isIncharge = incharge;
        _loading = false;
      });
    }
  }

  void _open(Map mod) {
    final native = MUi.str(mod['native']);
    final title = MUi.str(mod['title']);
    Widget screen;
    switch (native) {
      case 'challans':
        screen = const ChallanDirectionScreen();
        break;
      case 'challan_review':
        screen = const ReviewListScreen();
        break;
      case 'reports':
        screen = const ReportsScreen();
        break;
      default:
        screen = ModuleListScreen(module: MUi.str(mod['key']), title: title);
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('VISTEX'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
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
          return RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Welcome, ${snapshot.data ?? ''}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                // same as the web home page: what is waiting for you, money, production, open orders, stock value
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: const Icon(Icons.dashboard, color: Colors.indigo),
                    title: const Text('Dashboard', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text('What is waiting for you, sales, production, stock'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RecordScreen(module: 'dashboard', id: 0, title: 'Dashboard'))),
                  ),
                ),
                if (_loading) const Padding(padding: EdgeInsets.only(top: 40), child: Center(child: CircularProgressIndicator())),
                if (_error != null && !_loading)
                  Padding(
                    padding: const EdgeInsets.only(top: 30),
                    child: Column(children: [
                      Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
                      TextButton(onPressed: _load, child: const Text('Retry')),
                    ]),
                  ),
                for (final g in _groups) ..._section(g as Map),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _section(Map g) {
    final mods = ((g['modules'] as List?) ?? [])
        .map((m) => m as Map)
        .where((m) => MUi.str(m['native']) != 'challan_review' || _isIncharge)
        .toList();
    if (mods.isEmpty) return [];
    return [
      const SizedBox(height: 20),
      Text(MUi.str(g['title']), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
      const SizedBox(height: 10),
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        children: [for (final m in mods) _tile(m)],
      ),
    ];
  }

  Widget _tile(Map m) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _open(m),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.indigo.withOpacity(0.2)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(MUi.icon(MUi.str(m['icon'])), color: Colors.indigo, size: 28),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(MUi.str(m['title']), textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 11, color: Colors.black87)),
            ),
          ],
        ),
      ),
    );
  }
}
