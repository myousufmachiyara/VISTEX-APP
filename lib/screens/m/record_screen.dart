import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../services/mobile_service.dart';
import 'form_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'm_widgets.dart';
import 'module_list_screen.dart';
import '../review/review_list_screen.dart';

/// Opens a link from a record page: another record, or (id 0) a module's list with filters / the app's own screen.
void openLink(BuildContext context, String module, int id, Map<String, dynamic> link) {
  final url = MUi.str(link['url']);
  if (url.isNotEmpty) {
    // a photo / document: open it in the phone's viewer
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    return;
  }
  Widget screen;
  if (id > 0) {
    screen = RecordScreen(module: module, id: id);
  } else if (MUi.str(link['native']) == 'challan_review') {
    screen = const ReviewListScreen();
  } else {
    final f = <String, String>{};
    ((link['filters'] as Map?) ?? {}).forEach((k, v) => f['$k'] = '$v');
    screen = ModuleListScreen(module: module, title: MUi.str(link['label']), filters: f);
  }
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
}

/// One record of any module: its details, lines, linked records and the actions the user may take.
class RecordScreen extends StatefulWidget {
  final String module;
  final int id;
  final String title;
  const RecordScreen({super.key, required this.module, required this.id, this.title = ''});
  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final d = await MobileService.record(widget.module, widget.id);
      if (mounted) setState(() => _data = d);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _handleResult(Map<String, dynamic> res) async {
    if (!mounted) return;
    MUi.toast(context, MUi.str(res['message']).isEmpty ? 'Done.' : MUi.str(res['message']));
    final warnings = (res['warnings'] as List?) ?? [];
    if (warnings.isNotEmpty) {
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Please note'),
          content: SingleChildScrollView(child: Text(warnings.map(MUi.str).join('\n'))),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
        ),
      );
    }
    final t = res['target'];
    if (t is Map && t['id'] != null) {
      final mod = MUi.str(t['module']);
      final id = int.tryParse(MUi.str(t['id'])) ?? 0;
      if (mounted && (mod != widget.module || id != widget.id) && id > 0) {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => RecordScreen(module: mod, id: id)));
      }
    } else if (t is Map && t['id'] == null && MUi.str(t['module']) == widget.module) {
      // the record was deleted / closed and the web went back to the list
      final still = await _exists();
      if (!still && mounted) {
        Navigator.of(context).pop();
        return;
      }
    }
    await _load();
  }

  Future<bool> _exists() async {
    try {
      await MobileService.record(widget.module, widget.id);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _run(Map a) async {
    if (a['print'] != null) {
      final params = Map<String, String>.from((a['params'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? {});
      await MUi.openFile(context, MUi.str(a['print']), params);
      return;
    }
    if (a['form'] != null) {
      final ctx = Map<String, String>.from((a['ctx'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? {'id': '${widget.id}'});
      final res = await Navigator.of(context).push<Map<String, dynamic>>(
        MaterialPageRoute(builder: (_) => MFormScreen(module: MUi.str(a['module'] ?? widget.module), form: MUi.str(a['form']), ctx: ctx)),
      );
      if (res != null) await _handleResult(res);
      return;
    }
    final input = <String, dynamic>{};
    if (a['prompt'] is Map) {
      final p = Map<String, dynamic>.from(a['prompt'] as Map);
      final ctrl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(MUi.str(a['label'])),
          content: TextField(controller: ctrl, maxLines: 3, decoration: InputDecoration(labelText: MUi.str(p['label']))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('OK')),
          ],
        ),
      );
      if (ok != true) return;
      if (p['required'] == true && ctrl.text.trim().isEmpty) {
        if (mounted) MUi.toast(context, '${p['label']} is required.', error: true);
        return;
      }
      input[MUi.str(p['name'])] = ctrl.text.trim();
    } else if (MUi.str(a['confirm']).isNotEmpty) {
      if (!await MUi.confirm(context, MUi.str(a['confirm']))) return;
    }
    setState(() => _busy = true);
    try {
      final res = await MobileService.runAction(widget.module, widget.id, (a['index'] as num).toInt(), input);
      await _handleResult(res);
    } on ApiException catch (e) {
      if (mounted) MUi.toast(context, e.message, error: true);
    } catch (e) {
      if (mounted) MUi.toast(context, e.toString(), error: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final actions = (d?['actions'] as List?) ?? [];
    return Scaffold(
      appBar: AppBar(title: Text(d == null ? widget.title : MUi.str(d['title']))),
      body: d == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
                        const SizedBox(height: 12),
                        OutlinedButton(onPressed: _load, child: const Text('Retry')),
                      ]),
                    ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(MUi.str(d['title']), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        if (MUi.str(d['subtitle']).isNotEmpty) Text(MUi.str(d['subtitle']), style: const TextStyle(color: Colors.black54)),
                      ]),
                    ),
                    MUi.status(d['status']?.toString(), d['status_color']?.toString()),
                  ]),
                  if (MUi.str(d['alert']).isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.amber.shade200)),
                      child: Text(MUi.str(d['alert'])),
                    ),
                  const SizedBox(height: 12),
                  MSections(
                    sections: (d['sections'] as List?) ?? [],
                    onLink: (m, id, link) => openLink(context, m, id, link),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
      bottomNavigationBar: actions.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                color: Colors.white,
                child: _busy
                    ? const SizedBox(height: 44, child: Center(child: CircularProgressIndicator()))
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.end,
                        children: [
                          for (final a in actions)
                            _actionButton(Map<String, dynamic>.from(a as Map)),
                        ],
                      ),
              ),
            ),
    );
  }

  Widget _actionButton(Map<String, dynamic> a) {
    final style = MUi.str(a['style']);
    final label = Text(MUi.str(a['label']));
    if (style == 'primary' || style == 'success') {
      return ElevatedButton(
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          backgroundColor: style == 'success' ? Colors.green.shade700 : Colors.indigo,
        ),
        onPressed: () => _run(a),
        child: label,
      );
    }
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: style == 'danger' ? Colors.red.shade700 : null,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      onPressed: () => _run(a),
      child: label,
    );
  }
}
