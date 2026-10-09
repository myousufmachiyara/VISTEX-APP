import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/models.dart';
import '../../services/challan_service.dart';
import '../../services/api_client.dart';
import '../../widgets/transport_fields.dart';

class ChallanDirectScreen extends StatefulWidget {
  final CategoryOption category;
  const ChallanDirectScreen({super.key, required this.category});
  @override
  State<ChallanDirectScreen> createState() => _ChallanDirectScreenState();
}

class _ChallanDirectScreenState extends State<ChallanDirectScreen> {
  int _step = 0; // 0 = vendor, 1 = item entry, 2 = summary
  final _vendorCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _unitCtrl = TextEditingController();
  final _rateCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();
  final _transport = TransportControllers();
  final List<DirectItem> _items = [];
  final List<XFile> _images = [];
  final _picker = ImagePicker();
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_vendorCtrl, _nameCtrl, _qtyCtrl, _unitCtrl, _rateCtrl, _remarksCtrl]) {
      c.dispose();
    }
    _transport.dispose();
    super.dispose();
  }

  static const _unitChips = ['kg', 'pcs', 'meter', 'box', 'bag', 'ltr', 'dozen'];

  void _snack(String m, {bool error = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m), backgroundColor: error ? Colors.red : null));

  void _vendorOk() {
    if (_vendorCtrl.text.trim().isEmpty) return _snack('Enter the vendor name.');
    setState(() => _step = _items.isEmpty ? 1 : 2);
  }

  void _itemOk() {
    final qty = double.tryParse(_qtyCtrl.text) ?? 0;
    final rate = double.tryParse(_rateCtrl.text);
    if (_nameCtrl.text.trim().isEmpty) return _snack('Enter the item name.');
    if (qty <= 0) return _snack('Enter a quantity greater than zero.');
    if (_unitCtrl.text.trim().isEmpty) return _snack('Enter the unit.');
    if (rate == null || rate < 0) return _snack('Enter the rate.');

    _items.add(DirectItem(name: _nameCtrl.text.trim(), qty: qty, unit: _unitCtrl.text.trim(), rate: rate));
    _nameCtrl.clear(); _qtyCtrl.clear(); _unitCtrl.clear(); _rateCtrl.clear();
    setState(() => _step = 2);
  }

  Future<void> _camera() async {
    final img = await _picker.pickImage(source: ImageSource.camera, imageQuality: 75);
    if (img != null) setState(() => _images.add(img));
  }

  Future<void> _gallery() async {
    final imgs = await _picker.pickMultiImage(imageQuality: 75);
    setState(() => _images.addAll(imgs));
  }

  Future<void> _save() async {
    if (_items.isEmpty) return _snack('Add at least one item.');
    if (_images.isEmpty) return _snack('Add at least one photo.');
    final transportError = _transport.validate();
    if (transportError != null) return _snack(transportError);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ChallanService.createDirect(
        categoryId: widget.category.id,
        vendorName: _vendorCtrl.text.trim(),
        receivedDate: DateTime.now().toIso8601String().split('T').first,
        remarks: _remarksCtrl.text.trim(),
        transport: _transport.value,
        items: _items,
        imagePaths: _images.map((x) => x.path).toList(),
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
      messenger.showSnackBar(const SnackBar(content: Text('Challan saved — sent to the category incharge for review.')));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Without PO  •  بغیر PO کے خریداری')),
      body: Padding(padding: const EdgeInsets.all(16), child: [_vendorStep, _itemStep, _summaryStep][_step]()),
    );
  }

  Widget _vendorStep() => ListView(children: [
        const Text('Vendor name', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('Type who you bought from.', style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 16),
        TextField(controller: _vendorCtrl, autofocus: true, textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Vendor name', prefixIcon: Icon(Icons.storefront))),
        const SizedBox(height: 20),
        ElevatedButton(onPressed: _vendorOk, child: const Text('OK')),
      ]);

  Widget _itemStep() => ListView(children: [
        Text('Item ${_items.length + 1}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        TextField(controller: _nameCtrl, autofocus: true, textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Item name')),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextField(controller: _qtyCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Quantity'))),
          const SizedBox(width: 12),
          Expanded(child: TextField(controller: _unitCtrl, decoration: const InputDecoration(labelText: 'Unit'))),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 6, children: _unitChips.map((u) => ActionChip(label: Text(u), onPressed: () => setState(() => _unitCtrl.text = u))).toList()),
        const SizedBox(height: 12),
        TextField(controller: _rateCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Rate (per unit)', prefixText: 'Rs. ')),
        const SizedBox(height: 20),
        ElevatedButton(onPressed: _itemOk, child: const Text('OK')),
        if (_items.isNotEmpty)
          TextButton(onPressed: () => setState(() => _step = 2), child: const Text('Cancel')),
      ]);

  Widget _summaryStep() {
    final total = _items.fold<double>(0, (s, i) => s + i.amount);
    return ListView(children: [
      Card(
        child: ListTile(
          leading: const Icon(Icons.storefront, color: Colors.indigo),
          title: Text(_vendorCtrl.text.trim(), style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(widget.category.name),
          trailing: IconButton(icon: const Icon(Icons.edit), onPressed: () => setState(() => _step = 0)),
        ),
      ),
      const SizedBox(height: 8),
      ..._items.asMap().entries.map((e) => Card(
            child: ListTile(
              title: Text(e.value.name),
              subtitle: Text('${e.value.qty} ${e.value.unit}  ×  Rs. ${e.value.rate}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('Rs. ${e.value.amount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => setState(() => _items.removeAt(e.key))),
              ]),
            ),
          )),
      Align(alignment: Alignment.centerRight,
          child: Padding(padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text('Total: Rs. ${total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)))),
      OutlinedButton.icon(icon: const Icon(Icons.add), label: const Text('Add Item'), onPressed: () => setState(() => _step = 1)),
      const SizedBox(height: 16),
      TransportFields(controllers: _transport),
      const SizedBox(height: 16),
      TextField(controller: _remarksCtrl, decoration: const InputDecoration(labelText: 'Remarks (optional)')),
      const SizedBox(height: 16),
      const Text('Bill / Goods Photos', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        ..._images.map((img) => Stack(children: [
              ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(img.path), width: 80, height: 80, fit: BoxFit.cover)),
              Positioned(right: 0, top: 0, child: InkWell(onTap: () => setState(() => _images.remove(img)),
                  child: const CircleAvatar(radius: 10, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 12, color: Colors.white)))),
            ])),
        _photoBtn(Icons.camera_alt, _camera),
        _photoBtn(Icons.photo_library, _gallery),
      ]),
      const SizedBox(height: 24),
      ElevatedButton(
        onPressed: _saving ? null : _save,
        child: _saving
            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Text('Save Challan'),
      ),
    ]);
  }

  Widget _photoBtn(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: Container(width: 80, height: 80,
            decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: Colors.grey)),
      );
}