import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/po_service.dart';
import 'po_detail_screen.dart';

class PoListScreen extends StatefulWidget {
  const PoListScreen({super.key});
  @override
  State<PoListScreen> createState() => _PoListScreenState();
}

class _PoListScreenState extends State<PoListScreen> {
  late Future<List<PoSummary>> _future;

  @override
  void initState() { super.initState(); _future = PoService.list(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Purchase Orders')),
      body: FutureBuilder<List<PoSummary>>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final list = snapshot.data!;
          if (list.isEmpty) return const Center(child: Text('No purchase orders.'));
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final po = list[i];
              return Card(
                child: ListTile(
                  title: Text(po.orderNo, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${po.vendorName} — ${po.type.toUpperCase()}'),
                  trailing: Chip(label: Text(po.status, style: const TextStyle(fontSize: 11))),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PoDetailScreen(id: po.id))),
                ),
              );
            },
          );
        },
      ),
    );
  }
}