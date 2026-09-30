import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/challan_service.dart';

class ChallanDetailScreen extends StatefulWidget {
  final int id;
  const ChallanDetailScreen({super.key, required this.id});
  @override
  State<ChallanDetailScreen> createState() => _ChallanDetailScreenState();
}

class _ChallanDetailScreenState extends State<ChallanDetailScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ChallanService.detail(widget.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Challan Detail')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final c = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(c['challan_no'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _row('Vendor', c['vendor_name']),
              _row('PO #', c['po']?['order_no'] ?? '—'),
              _row('Received Date', c['received_date']),
              _row('Status', c['status']),
              _row('Remarks', c['remarks'] ?? '—'),
              const SizedBox(height: 16),
              const Text('Photos', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8, runSpacing: 8,
                children: (c['images'] as List).map((url) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(imageUrl: url, width: 90, height: 90, fit: BoxFit.cover),
                )).toList(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      SizedBox(width: 110, child: Text(label, style: const TextStyle(color: Colors.grey))),
      Expanded(child: Text(value)),
    ]),
  );
}