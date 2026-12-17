import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../services/qc_service.dart';
import 'qc_detail_screen.dart';

/// Processed fabric waiting for QC, QC in progress, and recently closed.
class QcListScreen extends StatefulWidget {
  const QcListScreen({super.key});
  @override
  State<QcListScreen> createState() => _QcListScreenState();
}

class _QcListScreenState extends State<QcListScreen> {
  late Future<Map<String, dynamic>> _future;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _future = QcService.list();
  }

  Future<void> _reload() async {
    setState(() => _future = QcService.list());
    await _future.catchError((_) => <String, dynamic>{});
  }

  Future<void> _open(int id) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => QcDetailScreen(id: id)));
    _reload();
  }

  Future<void> _start(Map<String, dynamic> r) async {
    setState(() => _starting = true);
    try {
      final qc = await QcService.start(r['receiving_id'] as int);
      if (mounted) await _open(qc['id'] as int);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Widget _header(String text) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      );

  Widget _empty(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(text, style: const TextStyle(color: Colors.grey)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QC  •  Processed Fabric')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            final msg = snap.error is ApiException ? (snap.error as ApiException).message : 'Could not load QC.';
            return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(msg, textAlign: TextAlign.center)));
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final d = snap.data!;
          final awaiting = (d['awaiting'] as List?) ?? [];
          final open = (d['open'] as List?) ?? [];
          final closed = (d['closed'] as List?) ?? [];
          final canCreate = d['can_create'] == true;
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(padding: const EdgeInsets.all(12), children: [
              if (_starting) const LinearProgressIndicator(),
              _header('Waiting for QC (${awaiting.length})'),
              if (awaiting.isEmpty) _empty('Nothing waiting.'),
              ...awaiting.map((r) => Card(
                    child: ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.scale)),
                      title: Text('${r['receiving_no']}  ·  lot ${r['lot']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${r['mill']}\n${r['date']} · ${r['meters']} m'),
                      isThreeLine: true,
                      trailing: canCreate ? FilledButton(onPressed: _starting ? null : () => _start(r as Map<String, dynamic>), child: const Text('Start')) : null,
                    ),
                  )),
              _header('In progress (${open.length})'),
              if (open.isEmpty) _empty('No QC in progress.'),
              ...open.map((q) => Card(
                    child: ListTile(
                      leading: const CircleAvatar(backgroundColor: Color(0x33FF9800), child: Icon(Icons.edit_note, color: Colors.orange)),
                      title: Text('${q['qc_no']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('lot ${q['lot']} · ${q['mill']}\n${q['receiving_no']} · ${q['date']}'),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _open(q['id'] as int),
                    ),
                  )),
              _header('Recently closed'),
              if (closed.isEmpty) _empty('None yet.'),
              ...closed.map((q) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.check_circle, color: Colors.green),
                    title: Text('${q['qc_no']} · lot ${q['lot']}'),
                    subtitle: Text('${q['mill']} · ${q['date']}'),
                    onTap: () => _open(q['id'] as int),
                  )),
            ]),
          );
        },
      ),
    );
  }
}
