import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/pdc_service.dart';

class PdcDetailScreen extends StatefulWidget {
  final int id;
  const PdcDetailScreen({super.key, required this.id});
  @override
  State<PdcDetailScreen> createState() => _PdcDetailScreenState();
}

class _PdcDetailScreenState extends State<PdcDetailScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() { super.initState(); _future = PdcService.detail(widget.id); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PDC Detail')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final pdc = snapshot.data!;
          final cheques = (pdc['cheques'] as List).map((c) => PdcCheque.fromJson(c)).toList();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(pdc['pdc_no'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              Text('${pdc['party_name']} — Rs. ${pdc['amount']}'),
              const SizedBox(height: 16),
              const Text('Cheques', style: TextStyle(fontWeight: FontWeight.bold)),
              ...cheques.map((c) => Card(
                child: ListTile(
                  title: Text('Cheque #${c.sequenceNo} — Rs. ${c.amount}'),
                  subtitle: Text('${c.bankName ?? ''} ${c.chequeNo ?? ''}'),
                  trailing: Chip(label: Text(c.status, style: const TextStyle(fontSize: 11))),
                ),
              )),
            ],
          );
        },
      ),
    );
  }
}