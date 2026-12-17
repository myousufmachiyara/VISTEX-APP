import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../services/challan_service.dart';
import '../../widgets/voice_note_player.dart';
import '../review/review_screen.dart';
import 'challan_edit_screen.dart';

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

  void _reload() => setState(() => _future = ChallanService.detail(widget.id));

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(color: Colors.grey))),
          Expanded(child: Text(value)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Challan Detail')),
      floatingActionButton: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.data?['can_edit'] != true) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            icon: const Icon(Icons.edit),
            label: const Text('Edit'),
            onPressed: () async {
              final saved = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => ChallanEditScreen(challan: snap.data!)),
              );
              if (saved == true) _reload();
            },
          );
        },
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) return const Center(child: Text('Could not load challan.'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final c = snap.data!;
          final items = (c['items'] as List?) ?? [];
          final direct = (c['direct_items'] as List?) ?? [];
          final voice = c['objection_voice_url'] as String?;

          return ListView(padding: const EdgeInsets.all(16), children: [
            Text(c['challan_no'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _row('Vendor', '${c['vendor_name'] ?? '—'}'),
            if (c['category_name'] != null) _row('Category', '${c['category_name']}'),
            _row('PO #', c['po']?['order_no'] ?? 'Without PO'),
            _row('Received', '${c['received_date']}'),
            _row('Status', '${c['status_label'] ?? c['status']}'),
            if (c['decision_remarks'] != null) _row('Incharge note', '${c['decision_remarks']}'),
            if (c['reviewed_by'] != null) _row('Reviewed by', '${c['reviewed_by']}'),
            if (c['grn_no'] != null) _row('GRN', '${c['grn_no']}'),
            if (c['can_review'] == true)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.fact_check),
                  label: const Text('Inspect & Decide'),
                  onPressed: () async {
                    final done = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => ReviewScreen(challanId: widget.id)));
                    if (done == true) _reload();
                  },
                ),
              ),
            if (c['vendor_challan_no'] != null) _row("Vendor Challan #", '${c['vendor_challan_no']}'),
            if ((c['vehicle_no'] ?? '').toString().isNotEmpty) _row('Vehicle No.', '${c['vehicle_no']}'),
            if ((c['driver_name'] ?? '').toString().isNotEmpty) _row('Driver', '${c['driver_name']}'),
            if ((c['driver_contact'] ?? '').toString().isNotEmpty) _row('Driver Contact', '${c['driver_contact']}'),
            _row('Received by', '${c['received_by'] ?? ''}'),
            if ((c['remarks'] ?? '').toString().isNotEmpty) _row('Remarks', '${c['remarks']}'),

            if (c['has_objection'] == true || voice != null) ...[
              const Divider(height: 28),
              Row(children: [
                const Icon(Icons.warning_amber, color: Colors.deepOrange),
                const SizedBox(width: 6),
                const Text('Received with objection', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange)),
              ]),
              if ((c['objection_remarks'] ?? '').toString().isNotEmpty)
                Padding(padding: const EdgeInsets.only(top: 6), child: Text('${c['objection_remarks']}')),
              if (voice != null) VoiceNotePlayer(source: UrlSource(voice)),
            ],

            if (items.isNotEmpty) ...[
              const Divider(height: 28),
              const Text('Items', style: TextStyle(fontWeight: FontWeight.bold)),
              ...items.map((i) => ListTile(
                    dense: true,
                    title: Text('${i['product_name']}'),
                    subtitle: Text('Expected ${i['expected_qty']}  •  Gate ${i['received_qty']}${i['packs'] != null ? '  •  ${i['packs']} bags' : ''}'
                        '${(i['accepted_qty'] ?? 0) > 0 || (i['rejected_qty'] ?? 0) > 0 ? '\nAccepted ${i['accepted_qty']}  •  Rejected ${i['rejected_qty']}' : ''}'),
                    trailing: Text('${i['decision']}', style: const TextStyle(fontSize: 11)),
                  )),
            ],
            if (direct.isNotEmpty) ...[
              const Divider(height: 28),
              const Text('Items (without PO)', style: TextStyle(fontWeight: FontWeight.bold)),
              ...direct.map((i) => ListTile(
                    dense: true,
                    title: Text('${i['description']}'),
                    subtitle: Text('${i['quantity']} ${i['unit'] ?? ''}  ×  Rs. ${i['unit_price']}'),
                    trailing: Text('Rs. ${i['amount']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  )),
            ],

            const Divider(height: 28),
            const Text('Photos', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: (c['images'] as List).map((url) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(imageUrl: url, width: 90, height: 90, fit: BoxFit.cover),
                )).toList()),
            const SizedBox(height: 80),
          ]);
        },
      ),
    );
  }
}