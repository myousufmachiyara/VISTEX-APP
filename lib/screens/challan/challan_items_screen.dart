import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/models.dart';
import '../../services/challan_service.dart';
import '../../services/api_client.dart';

class ChallanItemsScreen extends StatefulWidget {
  final PoOption po;
  final VendorOption vendor;
  const ChallanItemsScreen({super.key, required this.po, required this.vendor});
  @override
  State<ChallanItemsScreen> createState() => _ChallanItemsScreenState();
}

class _ChallanItemsScreenState extends State<ChallanItemsScreen> {
  List<ChallanLineItem> _items = [];
  bool _loading = true;
  bool _submitting = false;
  bool _hasObjection = false;
  final _objectionCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();
  final _vendorChallanNoCtrl = TextEditingController();
  final List<XFile> _images = [];
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await ChallanService.expectedItems(widget.po.id);
    setState(() { _items = items; _loading = false; });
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
    if (_images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add at least one photo.')));
      return;
    }
    setState(() => _submitting = true);
    try {
      await ChallanService.create(
        purchaseOrderId: widget.po.id,
        receivedDate: DateTime.now().toIso8601String().split('T').first,
        vendorChallanNo: _vendorChallanNoCtrl.text.isEmpty ? null : _vendorChallanNoCtrl.text,
        hasObjection: _hasObjection,
        objectionRemarks: _hasObjection ? _objectionCtrl.text : null,
        remarks: _remarksCtrl.text.isEmpty ? null : _remarksCtrl.text,
        items: _items,
        imagePaths: _images.map((x) => x.path).toList(),
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst == false && r.settings.name == null);
      Navigator.of(context).pop();
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Challan logged successfully.')));
    } on ApiException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.red));
    } finally {
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.po.orderNo)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('${widget.vendor.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 16),
                TextField(controller: _vendorChallanNoCtrl,
                    decoration: const InputDecoration(labelText: "Vendor's Challan # (optional)")),
                const SizedBox(height: 16),
                const Text('Items Received', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ..._items.asMap().entries.map((e) {
                  final idx = e.key; final item = e.value;
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.description, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text('Expected: ${item.expectedQty}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          const SizedBox(height: 8),
                          TextFormField(
                            initialValue: item.receivedQty.toString(),
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Received Qty', isDense: true),
                            onChanged: (v) => _items[idx].receivedQty = double.tryParse(v) ?? 0,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 16),
                SwitchListTile(
                  value: _hasObjection,
                  onChanged: (v) => setState(() => _hasObjection = v),
                  title: const Text('Receive with Objection'),
                  subtitle: const Text('Short quantity, damage, wrong item, etc.'),
                ),
                if (_hasObjection)
                  TextField(
                    controller: _objectionCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Objection Details', hintText: 'Describe the issue'),
                  ),
                const SizedBox(height: 16),
                TextField(controller: _remarksCtrl, decoration: const InputDecoration(labelText: 'Remarks (optional)')),
                const SizedBox(height: 20),
                const Text('Challan Photos', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: [
                    ..._images.map((img) => ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(File(img.path), width: 80, height: 80, fit: BoxFit.cover),
                    )),
                    InkWell(
                      onTap: _addPhoto,
                      child: Container(
                        width: 80, height: 80,
                        decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.camera_alt, color: Colors.grey),
                      ),
                    ),
                    InkWell(
                      onTap: _addFromGallery,
                      child: Container(
                        width: 80, height: 80,
                        decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.photo_library, color: Colors.grey),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Submit Challan'),
                ),
              ],
            ),
    );
  }
}