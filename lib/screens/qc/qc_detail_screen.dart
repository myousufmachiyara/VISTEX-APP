import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../services/qc_service.dart';

/// One QC: kanta weights per pattern (net kg, actual GSM), final A / B / C, reprocess, shortage, defects; save or close.
class QcDetailScreen extends StatefulWidget {
  final int id;
  const QcDetailScreen({super.key, required this.id});
  @override
  State<QcDetailScreen> createState() => _QcDetailScreenState();
}

class _QcLine {
  final Map<String, dynamic> src;
  final Map<String, TextEditingController> c = {};
  final Set<String> defects;
  _QcLine(this.src) : defects = Set<String>.from((src['defects'] as List?) ?? []) {
    for (final k in ['rolls', 'gross_kg', 'tare_kg', 'measured_meters', 'width_inch', 'expected_gsm',
                     'final_a', 'final_b', 'final_c', 'reprocess_qty', 'shortage_qty', 'defect_notes']) {
      final v = src[k];
      c[k] = TextEditingController(text: v == null ? '' : _fmt(v));
    }
  }
  static String _fmt(dynamic v) {
    if (v is num) return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
    return v.toString();
  }
  double n(String k) => double.tryParse(c[k]!.text.trim()) ?? 0;
  double get received => (src['received_total'] as num).toDouble();
  double get accounted => n('final_a') + n('final_b') + n('final_c') + n('reprocess_qty') + n('shortage_qty');
  double? get netKg => c['gross_kg']!.text.trim().isEmpty ? null : (n('gross_kg') - n('tare_kg')).clamp(0, double.infinity).toDouble();
  double? get actualGsm {
    final net = netKg; final m = n('measured_meters') > 0 ? n('measured_meters') : received; final w = n('width_inch');
    if (net == null || net <= 0 || m <= 0 || w <= 0) return null;
    return net * 1000 / (m * w * 0.0254);
  }
  Map<String, dynamic> toJson() => {
        for (final e in c.entries) e.key: e.value.text.trim(),
        'defects': defects.toList(),
      };
}

class _QcDetailScreenState extends State<QcDetailScreen> {
  Map<String, dynamic>? _qc;
  List<_QcLine> _lines = [];
  final _claim = TextEditingController();
  final _reason = TextEditingController();
  final _remarks = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _bind(Map<String, dynamic> qc) {
    _qc = qc;
    _lines = ((qc['items'] as List?) ?? []).map((e) => _QcLine(Map<String, dynamic>.from(e))).toList();
    final claim = (qc['claim_amount'] as num?) ?? 0;
    _claim.text = claim > 0 ? claim.toString() : '';
    _reason.text = qc['claim_reason'] ?? '';
    _remarks.text = qc['remarks'] ?? '';
  }

  Future<void> _load() async {
    try {
      final qc = await QcService.detail(widget.id);
      if (mounted) setState(() => _bind(qc));
    } catch (e) {
      if (mounted) setState(() => _error = e is ApiException ? e.message : 'Could not load QC.');
    }
  }

  Future<void> _save({required bool close}) async {
    if (close) {
      final bad = _lines.where((l) => (l.accounted - l.received).abs() > 0.001).toList();
      if (bad.isNotEmpty) {
        _snack('${bad.first.src['product']}: A + B + C + reprocess + shortage must equal ${_QcLine._fmt(bad.first.received)} m.');
        return;
      }
      final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Close QC?'),
        content: const Text('Stock will be regraded and any claim posted to the mill. This cannot be undone.'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Close QC'))],
      ));
      if (ok != true) return;
    }
    setState(() => _busy = true);
    try {
      final qc = await QcService.save(widget.id, {
        'inspection_date': _qc!['inspection_date'],
        'claim_amount': _claim.text.trim(),
        'claim_reason': _reason.text.trim(),
        'remarks': _remarks.text.trim(),
        'items': {for (final l in _lines) '${l.src['id']}': l.toJson()},
        'close': close,
      });
      if (!mounted) return;
      setState(() => _bind(qc));
      _snack(close ? 'QC closed.' : 'Saved.');
    } catch (e) {
      _snack(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Widget _num(_QcLine l, String key, String label, bool editable) => SizedBox(
        width: 104,
        child: TextField(
          controller: l.c[key],
          enabled: editable,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: label, isDense: true, border: const OutlineInputBorder()),
          onChanged: (_) => setState(() {}),
        ),
      );

  Widget _lineCard(_QcLine l, bool editable) {
    final net = l.netKg; final gsm = l.actualGsm; final eg = l.n('expected_gsm');
    final variance = (gsm != null && eg > 0) ? (gsm - eg) / eg * 100 : null;
    final measured = l.n('measured_meters');
    final ok = (l.accounted - l.received).abs() < 0.001;
    final defects = ((_qc!['defect_options'] as List?) ?? []).cast<Map>();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${l.src['product']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          Text('Lot ${l.src['lot_no']} · received A ${_QcLine._fmt(l.src['received_a'])} · B ${_QcLine._fmt(l.src['received_b'])} · C ${_QcLine._fmt(l.src['received_c'])} = ${_QcLine._fmt(l.received)} m',
              style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 10),
          const Text('KANTA (WEIGHT CHECK)', style: TextStyle(fontSize: 11, color: Colors.grey, letterSpacing: 0.5)),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _num(l, 'rolls', 'Rolls', editable), _num(l, 'gross_kg', 'Gross kg', editable), _num(l, 'tare_kg', 'Tare kg', editable),
            _num(l, 'measured_meters', 'Measured m', editable), _num(l, 'width_inch', 'Width "', editable), _num(l, 'expected_gsm', 'GSM (PO)', editable),
          ]),
          const SizedBox(height: 6),
          Wrap(spacing: 16, children: [
            Text('Net: ${net == null ? '—' : '${net.toStringAsFixed(2)} kg'}'),
            Text('Actual GSM: ${gsm == null ? '—' : gsm.toStringAsFixed(1)}'),
            if (variance != null)
              Text('${variance > 0 ? '+' : ''}${variance.toStringAsFixed(1)}%',
                  style: TextStyle(fontWeight: FontWeight.bold, color: variance.abs() > 5 ? Colors.red : Colors.green)),
          ]),
          if (measured > 0 && measured < l.received - 0.001)
            Padding(padding: const EdgeInsets.only(top: 4), child: Text('Measured ${_QcLine._fmt(l.received - measured)} m less than the challan — enter it as shortage to charge the mill.',
                style: const TextStyle(color: Colors.red, fontSize: 12))),
          const SizedBox(height: 12),
          const Text('RESULT (METERS)', style: TextStyle(fontSize: 11, color: Colors.grey, letterSpacing: 0.5)),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _num(l, 'final_a', 'A quality', editable), _num(l, 'final_b', 'B quality', editable), _num(l, 'final_c', 'C quality', editable),
            _num(l, 'reprocess_qty', 'Reprocess', editable), _num(l, 'shortage_qty', 'Shortage', editable),
          ]),
          const SizedBox(height: 6),
          Text('${_QcLine._fmt(double.parse(l.accounted.toStringAsFixed(3)))} / ${_QcLine._fmt(l.received)} m${ok ? '  ✓' : '  — must match'}',
              style: TextStyle(fontWeight: FontWeight.bold, color: ok ? Colors.green : Colors.red)),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 0, children: defects.map((d) {
            final key = d['key'] as String;
            return FilterChip(
              label: Text(d['label'] as String, style: const TextStyle(fontSize: 12)),
              selected: l.defects.contains(key),
              onSelected: editable ? (v) => setState(() => v ? l.defects.add(key) : l.defects.remove(key)) : null,
            );
          }).toList()),
          TextField(controller: l.c['defect_notes'], enabled: editable, decoration: const InputDecoration(labelText: 'Defect notes (rolls, where, how bad)')),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return Scaffold(appBar: AppBar(title: const Text('QC')), body: Center(child: Text(_error!)));
    if (_qc == null) return Scaffold(appBar: AppBar(title: const Text('QC')), body: const Center(child: CircularProgressIndicator()));
    final q = _qc!; final editable = q['can_edit'] == true; final closed = q['status'] == 'Closed';
    return Scaffold(
      appBar: AppBar(title: Text('${q['qc_no']}')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        if (_busy) const LinearProgressIndicator(),
        Card(
          child: ListTile(
            title: Text('Lot ${q['lot']} · ${q['mill']}', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${q['receiving_no']}${q['challan_no'] != null ? ' · challan ${q['challan_no']}' : ''}\nStock at ${q['location']}'),
            isThreeLine: true,
            trailing: Chip(label: Text(closed ? 'Closed' : 'Open'), backgroundColor: closed ? Colors.green.shade100 : Colors.orange.shade100),
          ),
        ),
        ..._lines.map((l) => _lineCard(l, editable)),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              TextField(controller: _claim, enabled: editable, keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Quality claim on mill (PKR)')),
              TextField(controller: _reason, enabled: editable, decoration: const InputDecoration(labelText: 'Claim reason')),
              TextField(controller: _remarks, enabled: editable, decoration: const InputDecoration(labelText: 'Remarks')),
              if (closed) Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text('Shortage charged: ${q['shortage_amount']} · claim: ${q['claim_amount']}${(q['pdc_reduced_by'] as num? ?? 0) > 0 ? ' · PDC reduced by ${q['pdc_reduced_by']}' : ''}',
                    style: const TextStyle(color: Colors.grey)),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 70),
      ]),
      bottomNavigationBar: editable
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Expanded(child: OutlinedButton(onPressed: _busy ? null : () => _save(close: false), child: const Text('Save'))),
                  if (q['can_close'] == true) ...[
                    const SizedBox(width: 12),
                    Expanded(child: FilledButton(onPressed: _busy ? null : () => _save(close: true), child: const Text('Save & Close'))),
                  ],
                ]),
              ),
            )
          : null,
    );
  }
}
