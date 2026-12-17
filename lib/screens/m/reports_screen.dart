import 'package:flutter/material.dart';
import '../../services/mobile_service.dart';
import 'form_screen.dart';
import 'm_widgets.dart';

/// The web Reports centre: report families the user may see, then each report with its filters.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late Future<Map<String, dynamic>> _future = MobileService.reports();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(snap.error.toString(), style: const TextStyle(color: Colors.red)),
                TextButton(onPressed: () => setState(() => _future = MobileService.reports()), child: const Text('Retry')),
              ]),
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final fams = (snap.data!['families'] as List?) ?? [];
          if (fams.isEmpty) return const Center(child: Text('No reports available.'));
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final f in fams) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
                  child: Text(MUi.str((f as Map)['title']), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black54)),
                ),
                Card(
                  child: Column(children: [
                    for (final r in (f['reports'] as List? ?? []))
                      ListTile(
                        title: Text(MUi.str((r as Map)['title'])),
                        subtitle: MUi.str(r['desc']).isEmpty ? null : Text(MUi.str(r['desc']), maxLines: 2, overflow: TextOverflow.ellipsis),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => ReportScreen(group: MUi.str(f['group']), reportKey: MUi.str(r['key']), title: MUi.str(r['title'])),
                        )),
                      ),
                  ]),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class ReportScreen extends StatefulWidget {
  final String group;
  final String reportKey;
  final String title;
  const ReportScreen({super.key, required this.group, required this.reportKey, required this.title});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final Map<String, String> _filters = {};
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = false;
  bool _showFilters = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await MobileService.report(widget.group, widget.reportKey, _filters);
      final vals = Map<String, dynamic>.from((d['values'] as Map?) ?? {});
      vals.forEach((k, v) => _filters.putIfAbsent(k, () => MUi.str(v)));
      setState(() => _data = d);
    } catch (e) {
      setState(() => _error = e.toString());
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final filters = (d?['filters'] as List?) ?? [];
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (filters.isNotEmpty)
            IconButton(icon: Icon(_showFilters ? Icons.filter_alt_off : Icons.filter_alt), onPressed: () => setState(() => _showFilters = !_showFilters)),
          if (d?['csv'] is Map)
            IconButton(
              icon: const Icon(Icons.download),
              tooltip: 'Export CSV',
              onPressed: () {
                final csv = Map<String, dynamic>.from(d!['csv'] as Map);
                final p = Map<String, String>.from((csv['params'] as Map).map((k, v) => MapEntry('$k', '$v')));
                MUi.openFile(context, MUi.str(csv['route']), p);
              },
            ),
        ],
      ),
      body: d == null
          ? Center(child: _error != null ? Text(_error!, style: const TextStyle(color: Colors.red)) : const CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  if (_loading) const LinearProgressIndicator(),
                  if (_showFilters)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(children: [
                          for (final f in filters)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: MInput(
                                key: ValueKey('${(f as Map)['name']}-${_filters[f['name']]}'),
                                field: Map<String, dynamic>.from(f),
                                value: _filters[f['name']],
                                dense: true,
                                onChanged: (v) => _filters[MUi.str(f['name'])] = MUi.str(v),
                              ),
                            ),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(onPressed: () {
                              setState(() => _showFilters = false);
                              _load();
                            }, child: const Text('Show')),
                          ),
                        ]),
                      ),
                    ),
                  if (MUi.str(d['desc']).isNotEmpty)
                    Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(MUi.str(d['desc']), style: const TextStyle(color: Colors.black54, fontSize: 12))),
                  MSections(sections: [
                    {'type': 'table', 'title': '${d['count']} rows', 'columns': d['columns'], 'rows': d['rows'], 'footer': d['footer']},
                  ]),
                  for (final n in (d['notes'] as List? ?? []))
                    Padding(padding: const EdgeInsets.only(top: 4), child: Text('• ${MUi.str(n)}', style: const TextStyle(fontSize: 12, color: Colors.black54))),
                ],
              ),
            ),
    );
  }
}
