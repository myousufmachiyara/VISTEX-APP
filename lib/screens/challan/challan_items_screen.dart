import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/models.dart';
import '../../services/challan_service.dart';
import '../../services/api_client.dart';
import '../../widgets/transport_fields.dart';
import '../../widgets/voice_note_recorder.dart';

class ChallanItemsScreen extends StatefulWidget {
  final int poId;
  final String orderNo;
  final String vendorName;
  const ChallanItemsScreen({super.key, required this.poId, required this.orderNo, required this.vendorName});
  @override
  State<ChallanItemsScreen> createState() => _ChallanItemsScreenState();
}

class _ChallanItemsScreenState extends State<ChallanItemsScreen> {
  List<ChallanLineItem> _items = [];
  final Map<int, Key> _qtyKeys = {}; // rebuilds a quantity field after bags fill it
  final Map<int, Key> _packKeys = {}; // rebuilds a bags field after the quantity fills it
  bool _loading = true;
  bool _submitting = false;
  bool _hasObjection = false;
  String? _voicePath;
  final _objectionCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();
  final _vendorChallanNoCtrl = TextEditingController();
  final _transport = TransportControllers();
  final List<XFile> _images = [];
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _transport.dispose();
    _objectionCtrl.dispose();
    _remarksCtrl.dispose();
    _vendorChallanNoCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final items = await ChallanService.expectedItems(widget.poId);
      setState(() { _items = items; _loading = false; });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.red));
    }
  }

  Future<void> _addPhoto() async {
    final img = await _picker.pickImage(source: ImageSource.camera, imageQuality: 75);
    if (img != null) setState(() => _images.add(img));
  }

  Future<void> _addFromGallery() async {
    final imgs = await _picker.pickMultiImage(imageQuality: 75);
    setState(() => _images.addAll(imgs));
  }

  Future<void> _submit() async {
    final messenger = ScaffoldMessenger.of(context);
    if (_images.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('Add at least one photo.')));
      return;
    }
    // Not more than the PO has open ("Expected" is what is still open on the PO)
    for (final i in _items) {
      if (i.receivedQty > i.expectedQty + 0.0005) {
        messenger.showSnackBar(SnackBar(content: Text('${i.description}: ${i.receivedQty} is more than the ${i.expectedQty} ${i.unit} open on the PO.')));
        return;
      }
    }
    final transportError = _transport.validate();
    if (transportError != null) {
      messenger.showSnackBar(SnackBar(content: Text(transportError)));
      return;
    }
    if (_hasObjection && _objectionCtrl.text.trim().isEmpty && _voicePath == null) {
      messenger.showSnackBar(const SnackBar(content: Text('Add an objection note or record a voice note.')));
      return;
    }
    setState(() => _submitting = true);
    try {
      await ChallanService.create(
        purchaseOrderId: widget.poId,
        receivedDate: DateTime.now().toIso8601String().split('T').first,
        vendorChallanNo: _vendorChallanNoCtrl.text.trim().isEmpty ? null : _vendorChallanNoCtrl.text.trim(),
        hasObjection: _hasObjection,
        objectionRemarks: _hasObjection ? _objectionCtrl.text.trim() : null,
        voicePath: _hasObjection ? _voicePath : null,
        remarks: _remarksCtrl.text.trim().isEmpty ? null : _remarksCtrl.text.trim(),
        transport: _transport.value,
        items: _items,
        imagePaths: _images.map((x) => x.path).toList(),
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
      messenger.showSnackBar(const SnackBar(content: Text('Challan logged successfully.')));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.orderNo)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(widget.vendorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 16),
                TextField(controller: _vendorChallanNoCtrl, decoration: const InputDecoration(labelText: "Vendor's Challan # (optional)")),
                const SizedBox(height: 16),
                TransportFields(controllers: _transport),
                const SizedBox(height: 16),
                const Text('Items Received', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (_items.isEmpty) const Text('Nothing outstanding on this PO.', style: TextStyle(color: Colors.grey)),
                ..._items.asMap().entries.map((e) {
                  final idx = e.key;
                  final item = e.value;
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(item.description, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('Expected: ${item.expectedQty} ${item.unit}${item.qtyPerPack != null && item.qtyPerPack! > 1 ? '  (${item.qtyPerPack} per pack)' : ''}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        const SizedBox(height: 8),
                        TextFormField(
                          key: _packKeys[idx],
                          initialValue: item.packs == null ? '' : '${item.packs}',
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'No. of Bags / Packs', isDense: true),
                          onChanged: (v) => setState(() {
                            final n = double.tryParse(v);
                            _items[idx].packs = n;
                            // Known pack size: fill the quantity counted
                            if (n != null && item.qtyPerPack != null && !item.graded) {
                              _items[idx].receivedQty = double.parse((n * item.qtyPerPack!).toStringAsFixed(3));
                              _qtyKeys[idx] = UniqueKey();
                            }
                          }),
                        ),
                        const SizedBox(height: 8),
                        if (item.graded) ...[
                          Row(children: [
                            for (final g in const ['A', 'B', 'C']) ...[
                              Expanded(child: TextFormField(
                                initialValue: (g == 'A' ? item.qtyA : g == 'B' ? item.qtyB : item.qtyC).toString(),
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: InputDecoration(labelText: '$g quality', isDense: true),
                                onChanged: (v) => setState(() {
                                  final q = double.tryParse(v) ?? 0;
                                  if (g == 'A') _items[idx].setGrades(a: q);
                                  if (g == 'B') _items[idx].setGrades(b: q);
                                  if (g == 'C') _items[idx].setGrades(c: q);
                                }),
                              )),
                              if (g != 'C') const SizedBox(width: 8),
                            ],
                          ]),
                          const SizedBox(height: 6),
                          Text('Total received: ${item.receivedQty}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        ] else
                          TextFormField(
                            key: _qtyKeys[idx],
                            initialValue: item.receivedQty.toString(),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Received Qty', isDense: true),
                            onChanged: (v) => setState(() {
                              final q = double.tryParse(v) ?? 0;
                              _items[idx].receivedQty = q;
                              // Known pack size: keep the bag count in step
                              if (item.qtyPerPack != null && item.qtyPerPack! > 0) {
                                _items[idx].packs = double.parse((q / item.qtyPerPack!).toStringAsFixed(2));
                                _packKeys[idx] = UniqueKey();
                              }
                            }),
                          ),
                      ]),
                    ),
                  );
                }),
                if (_items.any((i) => i.packs != null))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('Total bags / packs: ${_items.fold<double>(0, (t, i) => t + (i.packs ?? 0))}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                const SizedBox(height: 12),
                SwitchListTile(
                  value: _hasObjection,
                  onChanged: (v) => setState(() => _hasObjection = v),
                  title: const Text('Receive with Objection'),
                  subtitle: const Text('Short quantity, damage, wrong item, etc.'),
                ),
                if (_hasObjection)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: VoiceNoteRecorder(
                      textController: _objectionCtrl,
                      hint: 'Type the objection, or hold the mic to record…',
                      onVoiceChanged: (p) => _voicePath = p,
                    ),
                  ),
                const SizedBox(height: 16),
                TextField(controller: _remarksCtrl, decoration: const InputDecoration(labelText: 'Remarks (optional)')),
                const SizedBox(height: 20),
                const Text('Challan Photos', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  ..._images.map((img) => Stack(children: [
                        ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(img.path), width: 80, height: 80, fit: BoxFit.cover)),
                        Positioned(
                          right: 0, top: 0,
                          child: InkWell(
                            onTap: () => setState(() => _images.remove(img)),
                            child: const CircleAvatar(radius: 10, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 12, color: Colors.white)),
                          ),
                        ),
                      ])),
                  _photoButton(Icons.camera_alt, _addPhoto),
                  _photoButton(Icons.photo_library, _addFromGallery),
                ]),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: (_submitting || _items.isEmpty) ? null : _submit,
                  child: _submitting
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Submit Challan'),
                ),
              ],
            ),
    );
  }

  Widget _photoButton(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: Container(
          width: 80, height: 80,
          decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: Colors.grey),
        ),
      );
}