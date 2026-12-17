import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../services/gate_pass_service.dart';
import 'gate_pass_detail_screen.dart';

/// Challan OUT: approved gate passes waiting at the gate, and what left today.
class GatePassListScreen extends StatefulWidget {
  const GatePassListScreen({super.key});
  @override
  State<GatePassListScreen> createState() => _GatePassListScreenState();
}

class _GatePassListScreenState extends State<GatePassListScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = GatePassService.list();
  }

  Future<void> _reload() async {
    setState(() => _future = GatePassService.list());
    await _future.catchError((_) => <String, dynamic>{});
  }

  Widget _tile(Map<String, dynamic> g, {required bool waiting}) => Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: (waiting ? Colors.orange : Colors.green).withOpacity(0.15),
            child: Icon(waiting ? Icons.north_east : Icons.check, color: waiting ? Colors.orange : Colors.green),
          ),
          title: Text('${g['movement_no']}', style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('${g['from']} → ${g['to']}\n'
              '${g['item_count']} item(s) · ${g['total_qty']}'
              '${waiting ? '' : ' · out ${(g['dispatched_at'] ?? '').toString().split(' ').last}'}'),
          isThreeLine: true,
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            final done = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => GatePassDetailScreen(id: g['id'] as int)));
            if (done == true) _reload();
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Challan OUT  •  Gate Passes')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            final msg = snap.error is ApiException ? (snap.error as ApiException).message : 'Could not load gate passes.';
            return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(msg, textAlign: TextAlign.center)));
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final waiting = (snap.data!['waiting'] as List?) ?? [];
          final today = (snap.data!['today'] as List?) ?? [];
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(padding: const EdgeInsets.all(12), children: [
              Text('Waiting to leave (${waiting.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 6),
              if (waiting.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('No gate passes waiting.', style: TextStyle(color: Colors.grey))),
              ...waiting.map((g) => _tile(g as Map<String, dynamic>, waiting: true)),
              const SizedBox(height: 18),
              Text('Left today (${today.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 6),
              if (today.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('Nothing has left today.', style: TextStyle(color: Colors.grey))),
              ...today.map((g) => _tile(g as Map<String, dynamic>, waiting: false)),
            ]),
          );
        },
      ),
    );
  }
}
