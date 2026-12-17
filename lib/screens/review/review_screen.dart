import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../services/review_service.dart';
import '../../widgets/voice_note_player.dart';

/// Category incharge inspects one gate challan and decides:
/// accept / accept with objection / request PO amendment / reject.
class ReviewScreen extends StatefulWidget {
  final int challanId;
  const ReviewScreen({super.key, required this.challanId});
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  ReviewData? _data;
  String? _error;
  bool _submitting = false;
  String _decision = 'accept';
  bool _isFinal = false;
  final _remarksCtrl = TextEditingController();
  final _metersCtrl = TextEditingController(); // weaving amendment: new total meters
  final _rateCtrl = TextEditingController(); // weaving amendment: new rate per pick

  static const _decisionColors = {
    'accept': Colors.green,
    'accept_with_objection': Colors.orange,
    'amend': Colors.blue,
    'reject': Colors.red,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _remarksCtrl.dispose();
    _metersCtrl.dispose();
    _rateCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await ReviewService.load(widget.challanId);
      if (!mounted) return;
      setState(() => _data = d);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    }
  }

  bool get _anyRejected => _data!.lines.any((l) => l.rejectedQty > 0.0001);
  bool get _anyOver => _data!.lines.any((l) => l.overOutstanding);

  String? _validate() {
    if (_decision != 'accept' && _remarksCtrl.text.trim().isEmpty) {
      return 'Add remarks explaining this decision.';
    }
    if (_decision == 'accept' && _anyRejected) {
      return 'Some quantity is rejected — choose "Accept with objection".';
    }
    if ((_decision == 'accept' || _decision == 'accept_with_objection') && _anyOver) {
      return 'Accepted quantity is more than outstanding. Request a PO amendment first.';
    }
    if ((_decision == 'accept' || _decision == 'accept_with_objection') &&
        _data!.lines.every((l) => l.acceptedQty <= 0.0001)) {
      return 'Nothing accepted. Use "Reject" to send the whole delivery back.';
    }
    return null;
  }

  Future<void> _submit() async {
    final messenger = ScaffoldMessenger.of(context);
    final problem = _validate();
    if (problem != null) {
      messenger.showSnackBar(SnackBar(content: Text(problem), backgroundColor: Colors.red));
      return;
    }
    final label = _data!.decisions[_decision] ?? _decision;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm decision'),
        content: Text('$label for ${_data!.challan['challan_no']}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirm')),
        ],
      ),
    );
    if (ok != true) return;

    final amend = <String, dynamic>{};
    if (_decision == 'amend' && _data!.isWeaving) {
      final m = double.tryParse(_metersCtrl.text.trim());
      final r = double.tryParse(_rateCtrl.text.trim());
      if (m != null) amend['total_meters_required'] = m;
      if (r != null) amend['rate_per_pick'] = r;
    }

    setState(() => _submitting = true);
    try {
      final res = await ReviewService.submit(
        challanId: widget.challanId,
        decision: _decision,
        lines: _data!.lines,
        remarks: _remarksCtrl.text,
        isFinalReceiving: (_data!.isWeaving || _data!.isProcessing) && _isFinal,
        amend: amend,
      );
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(res['message'] ?? 'Saved.'), backgroundColor: Colors.green));
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(3);

  Widget _numField(String label, double? initial, ValueChanged<double?> onChanged, {bool error = false, String? hint}) {
    return TextFormField(
      initialValue: initial == null ? '' : _fmt(initial),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, hintText: hint, isDense: true, errorText: error ? 'Over outstanding' : null),
      onChanged: (v) => setState(() => onChanged(v.trim().isEmpty ? null : double.tryParse(v))),
    );
  }

  Widget _lineCard(ReviewLine l) {
    final amending = _decision == 'amend';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${l.description} ${l.unit.isNotEmpty ? '(${l.unit})' : ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Wrap(spacing: 12, runSpacing: 2, children: [
            _chip('Ordered', l.orderedQty),
            _chip('Received', l.alreadyReceived),
            _chip('Outstanding', l.outstanding, bold: true),
            _chip('Gate count', l.gateQty),
          ]),
          const SizedBox(height: 10),
          // Bags: pre-filled from the gate, the inspector can correct it
          SizedBox(width: 160, child: _numField('Bags / packs', l.gatePacks, (v) => l.gatePacks = v)),
          const SizedBox(height: 10),
          if (l.graded) ...[
            if (l.gateA + l.gateB + l.gateC > 0)
              Text('Gate: A ${_fmt(l.gateA)} · B ${_fmt(l.gateB)} · C ${_fmt(l.gateC)}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(child: _numField('A quality', l.qtyA, (v) => l.setGrades(a: v ?? 0))),
              const SizedBox(width: 8),
              Expanded(child: _numField('B quality', l.qtyB, (v) => l.setGrades(b: v ?? 0))),
              const SizedBox(width: 8),
              Expanded(child: _numField('C quality', l.qtyC, (v) => l.setGrades(c: v ?? 0))),
            ]),
            const SizedBox(height: 6),
            Text('Accepted: ${_fmt(l.acceptedQty)}${l.overOutstanding && !amending ? '  — over outstanding' : ''}',
                style: TextStyle(fontWeight: FontWeight.w600, color: l.overOutstanding && !amending ? Colors.red : null)),
            const SizedBox(height: 6),
          ],
          Row(children: [
            if (!l.graded) Expanded(child: _numField('Accept', l.acceptedQty, (v) => l.acceptedQty = v ?? 0, error: l.overOutstanding && !amending)),
            if (!l.graded) const SizedBox(width: 10),
            const SizedBox(width: 10),
            Expanded(child: _numField('Reject', l.rejectedQty, (v) => l.rejectedQty = v ?? 0)),
          ]),
          if (l.rejectedQty > 0) ...[
            const SizedBox(height: 8),
            TextFormField(
              initialValue: l.note,
              decoration: const InputDecoration(labelText: 'What is wrong with the rejected qty?', isDense: true),
              onChanged: (v) => l.note = v,
            ),
          ],
          if (amending && !_data!.isWeaving) ...[
            const SizedBox(height: 10),
            const Text('Amend PO line (leave blank for no change)', style: TextStyle(fontSize: 12, color: Colors.blue)),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(child: _numField('New PO qty', l.newQuantity, (v) => l.newQuantity = v, hint: _fmt(l.orderedQty))),
              const SizedBox(width: 10),
              Expanded(child: _numField('New rate', l.newRate, (v) => l.newRate = v, hint: 'unchanged')),
            ]),
          ],
        ]),
      ),
    );
  }

  Widget _chip(String label, double v, {bool bold = false}) => Text(
        '$label: ${_fmt(v)}',
        style: TextStyle(fontSize: 12, color: bold ? Colors.black : Colors.grey.shade700, fontWeight: bold ? FontWeight.bold : FontWeight.normal),
      );

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(appBar: AppBar(title: const Text('Inspect')), body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center))));
    }
    if (_data == null) {
      return Scaffold(appBar: AppBar(title: const Text('Inspect')), body: const Center(child: CircularProgressIndicator()));
    }
    final d = _data!;
    final c = d.challan;
    final images = List<String>.from(c['images'] ?? const []);
    final voice = c['objection_voice_url'] as String?;
    final lastAmend = c['last_amendment'] as Map<String, dynamic>?;
    final color = _decisionColors[_decision] ?? Colors.indigo;

    return Scaffold(
      appBar: AppBar(title: Text('${c['challan_no']}')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: color),
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text(d.decisions[_decision] ?? 'Submit'),
          ),
        ),
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('${d.po['order_no']} • ${d.po['vendor_name']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text('${d.po['category_name']} • arrived ${c['received_date']} • ${c['received_by']}', style: const TextStyle(color: Colors.grey)),
        if ((c['vendor_challan_no'] ?? '').toString().isNotEmpty) Text("Vendor challan #${c['vendor_challan_no']}", style: const TextStyle(color: Colors.grey)),
        if (TransportDetails.fromJson(c).isEmpty == false)
          Text(
            [
              if ((c['vehicle_no'] ?? '').toString().isNotEmpty) 'Vehicle ${c['vehicle_no']}',
              if ((c['driver_name'] ?? '').toString().isNotEmpty) 'Driver ${c['driver_name']}',
              if ((c['driver_contact'] ?? '').toString().isNotEmpty) '${c['driver_contact']}',
            ].join(' • '),
            style: const TextStyle(color: Colors.grey),
          ),

        if (c['has_objection'] == true) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(8)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Gatekeeper objection', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange)),
              if ((c['objection_remarks'] ?? '').toString().isNotEmpty) Text('${c['objection_remarks']}'),
              if (voice != null) VoiceNotePlayer(source: UrlSource(voice)),
            ]),
          ),
        ],

        if (lastAmend != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Amendment #${lastAmend['amendment_no']} ${lastAmend['status']}'.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
              ...List<String>.from(lastAmend['changes'] ?? const []).map((t) => Text(t, style: const TextStyle(fontSize: 12))),
              if (lastAmend['rejection_reason'] != null) Text('Reason: ${lastAmend['rejection_reason']}', style: const TextStyle(fontSize: 12)),
            ]),
          ),
        ],

        if (images.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 90,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: images
                  .map((u) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => showDialog(context: context, builder: (_) => Dialog(child: InteractiveViewer(child: CachedNetworkImage(imageUrl: u)))),
                          child: ClipRRect(borderRadius: BorderRadius.circular(8), child: CachedNetworkImage(imageUrl: u, width: 90, height: 90, fit: BoxFit.cover)),
                        ),
                      ))
                  .toList(),
            ),
          ),
        ],

        if (d.yarnAtMill.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Yarn at mill: ${d.yarnAtMill.map((y) => '${y['product_name']} ${y['balance_at_mill']} lbs').join(' · ')}',
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],

        const SizedBox(height: 16),
        const Text('Physical check', style: TextStyle(fontWeight: FontWeight.bold)),
        ...d.lines.map(_lineCard),
        if (_anyOver && _decision != 'amend' && _decision != 'reject')
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text('More than outstanding — choose "Request PO amendment" to raise the PO first.', style: TextStyle(color: Colors.red, fontSize: 12)),
          ),

        const SizedBox(height: 16),
        const Text('Decision', style: TextStyle(fontWeight: FontWeight.bold)),
        ...d.decisions.entries.map((e) => RadioListTile<String>(
              value: e.key,
              groupValue: _decision,
              dense: true,
              activeColor: _decisionColors[e.key],
              title: Text(e.value),
              onChanged: (v) => setState(() => _decision = v!),
            )),

        if (_decision == 'amend' && d.isWeaving) ...[
          TextField(controller: _metersCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'New total meters', hintText: '${d.lines.first.orderedQty}')),
          const SizedBox(height: 8),
          TextField(controller: _rateCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'New rate per pick (optional)')),
          const SizedBox(height: 8),
        ],
        if ((d.isWeaving || d.isProcessing) && (_decision == 'accept' || _decision == 'accept_with_objection'))
          CheckboxListTile(
            value: _isFinal,
            onChanged: (v) => setState(() => _isFinal = v ?? false),
            title: Text(d.isProcessing ? 'Final delivery' : 'Final receiving'),
            subtitle: Text(d.isProcessing
                ? 'Close the PO and consume all greige left at the mill (${_fmt(d.greigeInProcess)} m in process)'
                : 'Close the PO and consume all yarn left at the mill'),
            controlAffinity: ListTileControlAffinity.leading,
            dense: true,
          ),
        const SizedBox(height: 8),
        TextField(
          controller: _remarksCtrl,
          maxLines: 3,
          decoration: InputDecoration(labelText: _decision == 'accept' ? 'Remarks (optional)' : 'Remarks (required)'),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }
}
