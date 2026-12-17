import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/api_client.dart';
import '../../services/gate_pass_service.dart';
import '../../widgets/transport_fields.dart';

/// Gate check for one gate pass: tick each line as counted, add vehicle/driver/photos, let it out.
/// Pops `true` after a successful check-out.
class GatePassDetailScreen extends StatefulWidget {
  final int id;
  const GatePassDetailScreen({super.key, required this.id});
  @override
  State<GatePassDetailScreen> createState() => _GatePassDetailScreenState();
}

class _GatePassDetailScreenState extends State<GatePassDetailScreen> {
  Map<String, dynamic>? _g;
  String? _error;
  final Set<int> _counted = {};
  final _transport = TransportControllers();
  final _remarks = TextEditingController();
  final List<XFile> _images = [];
  final _picker = ImagePicker();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _transport.dispose();
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final g = await GatePassService.detail(widget.id);
      if (mounted) setState(() => _g = g);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _snack(String m, {bool error = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m), backgroundColor: error ? Colors.red : null));

  Future<void> _camera() async {
    final img = await _picker.pickImage(source: ImageSource.camera, imageQuality: 75);
    if (img != null) setState(() => _images.add(img));
  }

  Future<void> _letOut() async {
    final items = (_g!['items'] as List);
    if (_counted.length < items.length) return _snack('Tick every line once it is counted.');
    final err = _transport.validate();
    if (err != null) return _snack(err);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Let the goods out?'),
        content: Text('${_g!['movement_no']} will be marked as left through the gate. Stock leaves ${_g!['from']}.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Let Out')),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _saving = true);
    try {
      final res = await GatePassService.dispatch(
        id: widget.id,
        transport: _transport.value,
        remarks: _remarks.text,
        imagePaths: _images.map((x) => x.path).toList(),
      );
      if (!mounted) return;
      _snack(res['message'] ?? 'Checked out.');
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      _snack(e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _row(String label, String? value) => (value == null || value.isEmpty)
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 110, child: Text(label, style: const TextStyle(color: Colors.grey))),
            Expanded(child: Text(value)),
          ]),
        );

  @override
  Widget build(BuildContext context) {
    final g = _g;
    return Scaffold(
      appBar: AppBar(title: Text(g?['movement_no'] ?? 'Gate Pass')),
      body: _error != null
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center)))
          : g == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(padding: const EdgeInsets.all(16), children: [
                  Chip(label: Text('${g['status_label']}')),
                  _row('From', '${g['from']}'),
                  _row('To', '${g['to']}${g['to_vendor'] != null ? ' (${g['to_vendor']})' : ''}'),
                  _row('Processing PO', g['po_no']?.toString()),
                  _row('Approved by', g['approved_by']?.toString()),
                  _row('Remarks', g['remarks']?.toString()),
                  const Divider(height: 24),
                  Text(g['can_dispatch'] == true ? 'Count each line and tick it' : 'Items',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  ...List.generate((g['items'] as List).length, (i) {
                    final it = (g['items'] as List)[i];
                    final label = '${it['product']}${it['lot_no'] != null ? '  •  lot ${it['lot_no']}' : ''}';
                    final qty = '${it['quantity']} ${it['unit'] ?? ''}';
                    return g['can_dispatch'] == true
                        ? CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _counted.contains(i),
                            onChanged: (v) => setState(() => v == true ? _counted.add(i) : _counted.remove(i)),
                            title: Text(label),
                            secondary: Text(qty, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          )
                        : ListTile(contentPadding: EdgeInsets.zero, title: Text(label), trailing: Text(qty));
                  }),
                  if (g['can_dispatch'] == true) ...[
                    const SizedBox(height: 12),
                    TransportFields(controllers: _transport, initiallyExpanded: true),
                    const SizedBox(height: 12),
                    TextField(controller: _remarks, decoration: const InputDecoration(labelText: 'Remarks (optional)')),
                    const SizedBox(height: 16),
                    const Text('Photos (optional)', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      ..._images.map((img) => Stack(children: [
                            ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(img.path), width: 80, height: 80, fit: BoxFit.cover)),
                            Positioned(
                              right: 0,
                              top: 0,
                              child: InkWell(
                                onTap: () => setState(() => _images.remove(img)),
                                child: const CircleAvatar(radius: 10, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 12, color: Colors.white)),
                              ),
                            ),
                          ])),
                      InkWell(
                        onTap: _camera,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
                          child: const Icon(Icons.camera_alt, color: Colors.grey),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.north_east),
                      label: _saving
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text('Verified — Let Out (${_counted.length}/${(g['items'] as List).length})'),
                      onPressed: _saving ? null : _letOut,
                    ),
                  ] else ...[
                    const Divider(height: 24),
                    _row('Left at', g['dispatched_at']?.toString()),
                    _row('Checked by', g['dispatched_by']?.toString()),
                    _row('Vehicle', g['vehicle_no']?.toString()),
                    _row('Driver', [g['driver_name'], g['driver_contact']].where((x) => x != null && '$x'.isNotEmpty).join(' · ')),
                    _row('Gate remarks', g['gate_remarks']?.toString()),
                    if ((g['gate_images'] as List?)?.isNotEmpty == true)
                      Wrap(spacing: 8, runSpacing: 8, children: (g['gate_images'] as List).map((u) => ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: CachedNetworkImage(imageUrl: '$u', width: 90, height: 90, fit: BoxFit.cover),
                          )).toList()),
                  ],
                ]),
    );
  }
}
