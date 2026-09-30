import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/pdc_service.dart';
import 'pdc_detail_screen.dart';

class PdcListScreen extends StatefulWidget {
  const PdcListScreen({super.key});
  @override
  State<PdcListScreen> createState() => _PdcListScreenState();
}

class _PdcListScreenState extends State<PdcListScreen> {
  late Future<List<PdcSummary>> _future;

  @override
  void initState() { super.initState(); _future = PdcService.list(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PDC Cheques')),
      body: FutureBuilder<List<PdcSummary>>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final list = snapshot.data!;
          if (list.isEmpty) return const Center(child: Text('No PDCs.'));
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final p = list[i];
              return Card(
                child: ListTile(
                  title: Text(p.pdcNo, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${p.partyName}\nDue: ${p.dueDate}'),
                  isThreeLine: true,
                  trailing: Text('Rs. ${p.pendingAmount}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PdcDetailScreen(id: p.id))),
                ),
              );
            },
          );
        },
      ),
    );
  }
}