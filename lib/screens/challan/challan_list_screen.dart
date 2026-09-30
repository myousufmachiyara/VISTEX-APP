import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/challan_service.dart';
import 'challan_direction_screen.dart';   // was: challan_type_screen.dart
import 'challan_detail_screen.dart';

class ChallanListScreen extends StatefulWidget {
  const ChallanListScreen({super.key});
  @override
  State<ChallanListScreen> createState() => _ChallanListScreenState();
}

class _ChallanListScreenState extends State<ChallanListScreen> {
  late Future<List<ChallanSummary>> _future;

  @override
  void initState() {
    super.initState();
    _future = ChallanService.list();
  }

  void _refresh() => setState(() => _future = ChallanService.list());

  Color _statusColor(String s) {
    switch (s) {
      case 'Accepted': return Colors.green;
      case 'Rejected': return Colors.red;
      case 'PartiallyAccepted': return Colors.orange;
      default: return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Challans')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChallanTypeScreen()));
          _refresh();
        },
        icon: const Icon(Icons.add),
        label: const Text('New Challan'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _refresh(),
        child: FutureBuilder<List<ChallanSummary>>(
          future: _future,
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final list = snapshot.data!;
            if (list.isEmpty) return const Center(child: Text('No challans yet.'));
            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final c = list[i];
                return Card(
                  child: ListTile(
                    title: Text(c.challanNo, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${c.vendorName}${c.poOrderNo != null ? ' — ${c.poOrderNo}' : ''}\n${c.receivedDate}'),
                    isThreeLine: true,
                    trailing: Chip(
                      label: Text(c.status, style: const TextStyle(fontSize: 11, color: Colors.white)),
                      backgroundColor: _statusColor(c.status),
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => ChallanDetailScreen(id: c.id))),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}