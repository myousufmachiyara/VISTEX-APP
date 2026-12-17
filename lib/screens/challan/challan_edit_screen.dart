import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../services/challan_service.dart';
import '../../widgets/transport_fields.dart';
import '../../widgets/voice_note_player.dart';
import '../../widgets/voice_note_recorder.dart';

/// Edits a challan (with or without PO) until the category incharge inspects it.
/// Takes the map returned by GET /challans/{id}; pops `true` when saved.
class ChallanEditScreen extends StatefulWidget {
  final Map<String, dynamic> challan;
  const ChallanEditScreen({super.key, required this.challan});
  @override
  State<ChallanEditScreen> createState() => _ChallanEditScreenState();
}

class _PoLine {
  final int id;
  final String name;
  final double expected;
  final TextEditingController qty;
  final TextEditingController packs;
  final double? perPack; // PO pack size: bags × perPack = qty
  final double? maxQty;  // most the PO still has open for this line
  _PoLine(this.id, this.name, this.expected, double received, num? packs, {this.perPack, this.maxQty})
      : qty = TextEditingController(text: _fmt(received)),
        packs = TextEditingController(text: packs == null ? '' : _fmt(packs));
}

String _fmt(num v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

class _ChallanEditScreenState extends State<ChallanEditScreen> {
  late final Map<String, dynamic> c = widget.challan;
  late final bool _direct = c['entry_type'] == 'direct';

  late DateTime _receivedDate;
  final _vendorChallanCtrl = TextEditingController();
  final _vendorNameCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();
  final _objectionCtrl = TextEditingController();
  late final TransportControllers _transport;

  // Photos: server paths still kept (with their display URLs) + new local photos
  final List<MapEntry<String, String>> _keptImages = [];
  final List<XFile> _newImages = [];
  final _picker = ImagePicker();

  // PO challan
  final List<_PoLine> _lines = [];
  bool _hasObjection = false;
  String? _existingVoiceUrl;
  bool _removeVoice = false;
  String? _newVoicePath;

  // Direct challan
  List<CategoryOption> _categories = [];
  int? _categoryId;
  final List<DirectItem> _items = [];

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _receivedDate = DateTime.tryParse('${c['received_date']}') ?? DateTime.now();
    _vendorChallanCtrl.text = (c['vendor_challan_no'] ?? '').toString();
    _remarksCtrl.text = (c['remarks'] ?? '').toString();
    _transport = TransportControllers(TransportDetails.fromJson(c));

    final paths = List<String>.from(c['image_paths'] ?? const []);
    final urls = List<String>.from(c['images'] ?? const []);
    for (int i = 0; i < paths.length && i < urls.length; i++) {
      _keptImages.add(MapEntry(paths[i], urls[i]));
    }

    if (_direct) {
      _vendorNameCtrl.text = (c['direct_vendor_name'] ?? c['vendor_name'] ?? '').toString();
      _categoryId = c['category_id'] as int?;
      for (final i in (c['direct_items'] as List? ?? const [])) {
        _items.add(DirectItem(
          name: '${i['description']}',
          qty: (i['quantity'] as num).toDouble(),
          unit: (i['unit'] ?? '').toString(),
          rate: (i['unit_price'] as num).toDouble(),
        ));
      }
      _loadCategories();
    } else {
      for (final i in (c['items'] as List? ?? const [])) {
        _lines.add(_PoLine(i['id'] as int, '${i['product_name']}', (i['expected_qty'] as num).toDouble(), (i['received_qty'] as num).toDouble(), i['packs'] as num?,
            perPack: (i['qty_per_pack'] as num?)?.toDouble(), maxQty: (i['max_qty'] as num?)?.toDouble()));
      }
      _hasObjection = c['has_objection'] == true;
      _objectionCtrl.text = (c['objection_remarks'] ?? '').toString();
      _existingVoiceUrl = c['objection_voice_url'] as String?;
    }
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await ChallanService.categories();
      if (mounted) setState(() => _categories = cats);
    } on ApiException catch (_) {
      // Category stays as it is if the list can't be loaded
    }
  }

  @override
  void dispose() {
    for (final ctl in [_vendorChallanCtrl, _vendorNameCtrl, _remarksCtrl, _objectionCtrl]) {
      ctl.dispose();
    }
    for (final l in _lines) {
      l.qty.dispose();
      l.packs.dispose();
    }
    _transport.dispose();
    super.dispose();
  }

  void _snack(String m, {bool error = false}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m), backgroundColor: error ? Colors.red : null));

  String get _dateStr => _receivedDate.toIso8601String().split('T').first;

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _receivedDate,
      firstDate: _receivedDate.isBefore(DateTime(2020)) ? _receivedDate : DateTime(2020),
      lastDate: _receivedDate.isAfter(DateTime.now()) ? _receivedDate : DateTime.now(),
    );
    if (d != null) setState(() => _receivedDate = d);
  }

  Future<void> _camera() async {
    final img = await _picker.pickImage(source: ImageSource.camera, imageQuality: 75);
    if (img != null) setState(() => _newImages.add(img));
  }

  Future<void> _gallery() async {
    final imgs = await _picker.pickMultiImage(imageQuality: 75);
    setState(() => _newImages.addAll(imgs));
  }

  Future<void> _editItem([int? index]) async {
    final existing = index != null ? _items[index] : null;
    final name = TextEditingController(text: existing?.name ?? '');
    final qty = TextEditingController(text: existing != null ? _fmt(existing.qty) : '');
    final unit = TextEditingController(text: existing?.unit ?? '');
    final rate = TextEditingController(text: existing != null ? _fmt(existing.rate) : '');

    final result = await showDialog<DirectItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Item' : 'Edit Item'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Item name')),
            Row(children: [
              Expanded(child: TextField(controller: qty, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Quantity'))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: unit, decoration: const InputDecoration(labelText: 'Unit'))),
            ]),
            TextField(controller: rate, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Rate', prefixText: 'Rs. ')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final q = double.tryParse(qty.text) ?? 0;
              final r = double.tryParse(rate.text);
              if (name.text.trim().isEmpty || q <= 0 || unit.text.trim().isEmpty || r == null || r < 0) return;
              Navigator.pop(ctx, DirectItem(name: name.text.trim(), qty: q, unit: unit.text.trim(), rate: r));
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (result == null) return;
    setState(() {
      if (index != null) {
        _items[index] = result;
      } else {
        _items.add(result);
      }
    });
  }

  Future<void> _save() async {
    if (_keptImages.isEmpty && _newImages.isEmpty) return _snack('Keep at least one photo or add a new one.');
    final transportError = _transport.validate();
    if (transportError != null) return _snack(transportError);

    final fields = <String, String>{
      'received_date': _dateStr,
      'remarks': _remarksCtrl.text.trim(),
      ..._transport.value.toFields(),
    };

    if (_direct) {
      if (_vendorNameCtrl.text.trim().isEmpty) return _snack('Enter the vendor name.');
      if (_categoryId == null) return _snack('Select a category.');
      if (_items.isEmpty) return _snack('Add at least one item.');
      fields['category_id'] = '$_categoryId';
      fields['vendor_name'] = _vendorNameCtrl.text.trim();
      for (int i = 0; i < _items.length; i++) {
        fields.addAll(_items[i].toFields(i));
      }
    } else {
      final hasVoice = _newVoicePath != null || (_existingVoiceUrl != null && !_removeVoice);
      if (_hasObjection && _objectionCtrl.text.trim().isEmpty && !hasVoice) {
        return _snack('Add an objection note or record a voice note.');
      }
      fields['vendor_challan_no'] = _vendorChallanCtrl.text.trim();
      fields['has_objection'] = _hasObjection ? '1' : '0';
      fields['objection_remarks'] = _hasObjection ? _objectionCtrl.text.trim() : '';
      fields['remove_voice'] = _removeVoice ? '1' : '0';
      for (int i = 0; i < _lines.length; i++) {
        final q = double.tryParse(_lines[i].qty.text);
        if (q == null || q < 0) return _snack('Enter a valid quantity for ${_lines[i].name}.');
        final mx = _lines[i].maxQty;
        if (mx != null && q > mx + 0.0005) return _snack('${_lines[i].name}: only ${_fmt(mx)} is open on the PO.');
        fields['items[$i][id]'] = '${_lines[i].id}';
        fields['items[$i][received_qty]'] = q.toString();
        fields['items[$i][packs]'] = _lines[i].packs.text.trim();
      }
    }

    setState(() => _saving = true);
    try {
      final res = await ChallanService.update(
        id: c['id'] as int,
        fields: fields,
        keepImages: _keptImages.map((e) => e.key).toList(),
        newImagePaths: _newImages.map((x) => x.path).toList(),
        newVoicePath: _hasObjection ? _newVoicePath : null,
      );
      if (!mounted) return;
      _snack(res['message'] ?? 'Challan updated.');
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      _snack(e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Edit ${c['challan_no']}')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (!_direct)
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.receipt_long),
              title: Text('${c['po']?['order_no'] ?? ''}'),
              subtitle: Text('${c['vendor_name'] ?? ''}'),
            ),
          ),
        if (_direct) ...[
          DropdownButtonFormField<int>(
            value: _categories.any((x) => x.id == _categoryId) ? _categoryId : null,
            decoration: InputDecoration(labelText: 'Category', hintText: c['category_name']?.toString()),
            items: _categories.map((x) => DropdownMenuItem(value: x.id, child: Text(x.name))).toList(),
            onChanged: (v) => setState(() => _categoryId = v),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _vendorNameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Vendor name', prefixIcon: Icon(Icons.storefront)),
          ),
        ],
        const SizedBox(height: 12),
        InkWell(
          onTap: _pickDate,
          child: InputDecorator(
            decoration: const InputDecoration(labelText: 'Received date', prefixIcon: Icon(Icons.event)),
            child: Text(_dateStr),
          ),
        ),
        if (!_direct) ...[
          const SizedBox(height: 12),
          TextField(controller: _vendorChallanCtrl, decoration: const InputDecoration(labelText: "Vendor's Challan # (optional)")),
        ],
        const SizedBox(height: 16),
        TransportFields(controllers: _transport, initiallyExpanded: !_transport.value.isEmpty),
        const SizedBox(height: 16),

        if (!_direct) ..._poSection(),
        if (_direct) ..._directSection(),

        const SizedBox(height: 16),
        TextField(controller: _remarksCtrl, decoration: const InputDecoration(labelText: 'Remarks (optional)')),
        const SizedBox(height: 20),
        const Text('Challan Photos', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ..._keptImages.map((e) => _thumb(
                CachedNetworkImage(imageUrl: e.value, width: 80, height: 80, fit: BoxFit.cover),
                () => setState(() => _keptImages.remove(e)),
              )),
          ..._newImages.map((img) => _thumb(
                Image.file(File(img.path), width: 80, height: 80, fit: BoxFit.cover),
                () => setState(() => _newImages.remove(img)),
              )),
          _photoBtn(Icons.camera_alt, _camera),
          _photoBtn(Icons.photo_library, _gallery),
        ]),
        const SizedBox(height: 28),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text('Save Changes'),
        ),
      ]),
    );
  }

  List<Widget> _poSection() => [
        const Text('Items Received', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (_lines.isEmpty) const Text('No gate count on this challan.', style: TextStyle(color: Colors.grey)),
        ..._lines.map((l) => Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('Expected: ${_fmt(l.expected)}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: l.packs,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: 'No. of Bags / Packs', isDense: true,
                        helperText: l.perPack != null && l.perPack! > 1 ? '${_fmt(l.perPack!)} per pack' : null),
                    onChanged: (v) {
                      final n = double.tryParse(v);
                      if (n != null && l.perPack != null) l.qty.text = _fmt(double.parse((n * l.perPack!).toStringAsFixed(3)));
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: l.qty,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: 'Received Qty', isDense: true,
                        helperText: l.maxQty != null ? 'Max ${_fmt(l.maxQty!)} open on the PO' : null),
                    onChanged: (v) {
                      final q = double.tryParse(v);
                      if (q != null && l.perPack != null && l.perPack! > 0) l.packs.text = _fmt(double.parse((q / l.perPack!).toStringAsFixed(2)));
                    },
                  ),
                ]),
              ),
            )),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _hasObjection,
          onChanged: (v) => setState(() => _hasObjection = v),
          title: const Text('Receive with Objection'),
          subtitle: const Text('Short quantity, damage, wrong item, etc.'),
        ),
        if (_hasObjection) ...[
          if (_existingVoiceUrl != null && !_removeVoice && _newVoicePath == null)
            VoiceNotePlayer(source: UrlSource(_existingVoiceUrl!), onDelete: () => setState(() => _removeVoice = true)),
          VoiceNoteRecorder(
            textController: _objectionCtrl,
            hint: _existingVoiceUrl != null && !_removeVoice
                ? 'Type the objection, or hold the mic to replace the voice note…'
                : 'Type the objection, or hold the mic to record…',
            onVoiceChanged: (p) => setState(() => _newVoicePath = p),
          ),
        ],
      ];

  List<Widget> _directSection() {
    final total = _items.fold<double>(0, (s, i) => s + i.amount);
    return [
      const Text('Items', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      ..._items.asMap().entries.map((e) => Card(
            child: ListTile(
              onTap: () => _editItem(e.key),
              title: Text(e.value.name),
              subtitle: Text('${_fmt(e.value.qty)} ${e.value.unit}  ×  Rs. ${_fmt(e.value.rate)}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('Rs. ${e.value.amount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => setState(() => _items.removeAt(e.key))),
              ]),
            ),
          )),
      Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('Total: Rs. ${total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
      ),
      OutlinedButton.icon(icon: const Icon(Icons.add), label: const Text('Add Item'), onPressed: () => _editItem()),
    ];
  }

  Widget _thumb(Widget image, VoidCallback onRemove) => Stack(children: [
        ClipRRect(borderRadius: BorderRadius.circular(8), child: image),
        Positioned(
          right: 0,
          top: 0,
          child: InkWell(
            onTap: onRemove,
            child: const CircleAvatar(radius: 10, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 12, color: Colors.white)),
          ),
        ),
      ]);

  Widget _photoBtn(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: Colors.grey),
        ),
      );
}
