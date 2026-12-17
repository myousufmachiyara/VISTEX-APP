import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/mobile_service.dart';
import 'form_screen.dart';
import 'm_widgets.dart';
import 'record_screen.dart';

/// List of any web module: search, filters, paging, "New" buttons. Tapping a row opens its record page.
class ModuleListScreen extends StatefulWidget {
  final String module;
  final String title;
  final Map<String, String>? filters;
  const ModuleListScreen({super.key, required this.module, required this.title, this.filters});
  @override
  State<ModuleListScreen> createState() => _ModuleListScreenState();
}

class _ModuleListScreenState extends State<ModuleListScreen> {
  final _rows = <Map<String, dynamic>>[];
  final _search = TextEditingController();
  final _scroll = ScrollController();
  late Map<String, String> _filters;
  List _filterDefs = [];
  List _creates = [];
  bool _hasDetail = true;
  bool _loading = false;
  bool _hasMore = true;
  int _page = 0;
  int _total = 0;
  String? _error;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _filters = Map<String, String>.from(widget.filters ?? {});
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) _load();
    });
    _reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    _page = 0;
    _hasMore = true;
    _rows.clear();
    await _load();
  }

  Future<void> _load() async {
    if (_loading || !_hasMore) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await MobileService.list(widget.module, page: _page + 1, q: _search.text.trim(), filters: _filters);
      _page++;
      _rows.addAll(((res['rows'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map)));
      _hasMore = res['has_more'] == true;
      _total = (res['total'] as num?)?.toInt() ?? _rows.length;
      _filterDefs = (res['filters'] as List?) ?? [];
      _creates = (res['creates'] as List?) ?? [];
      _hasDetail = res['has_detail'] != false;
    } catch (e) {
      _error = e.toString();
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _openCreate(Map c) async {
    final res = await Navigator.of(context).push<Map<String, dynamic>>(MaterialPageRoute(
      builder: (_) => MFormScreen(module: widget.module, form: MUi.str(c['form']), ctx: Map<String, String>.from((c['ctx'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? {})),
    ));
    if (res == null || !mounted) return;
    await _afterSave(res);
  }

  Future<void> _afterSave(Map<String, dynamic> res) async {
    final target = res['target'];
    if (target is Map && target['id'] != null && MUi.str(target['module']).isNotEmpty) {
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => RecordScreen(module: MUi.str(target['module']), id: int.parse(MUi.str(target['id'])), title: widget.title),
      ));
    }
    _reload();
  }

  Future<void> _pickFilter(Map f) async {
    final name = MUi.str(f['name']);
    final opts = ((f['options'] as List?) ?? []).map((o) => Map<String, dynamic>.from(o as Map)).toList();
    if (f['type'] == 'date') {
      final now = DateTime.now();
      final cur = DateTime.tryParse(_filters[name] ?? '') ?? now;
      final d = await showDatePicker(context: context, initialDate: cur, firstDate: DateTime(2015), lastDate: DateTime(now.year + 2));
      if (d == null) return;
      setState(() => _filters[name] = d.toIso8601String().substring(0, 10));
      _reload();
      return;
    }
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(title: Text('All', style: TextStyle(color: Colors.indigo.shade700)), onTap: () => Navigator.pop(c, '')),
            for (final o in opts)
              ListTile(
                title: Text(MUi.str(o['label'])),
                trailing: _filters[name] == MUi.str(o['value']) ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(c, MUi.str(o['value'])),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    setState(() {
      if (picked.isEmpty) {
        _filters.remove(name);
      } else {
        _filters[name] = picked;
      }
    });
    _reload();
  }

  String _filterText(Map f) {
    final name = MUi.str(f['name']);
    final v = _filters[name];
    if (v == null || v.isEmpty) return MUi.str(f['label']);
    final opts = (f['options'] as List?) ?? [];
    for (final o in opts) {
      if (MUi.str((o as Map)['value']) == v) return '${f['label']}: ${o['label']}';
    }
    return '${f['label']}: $v';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      floatingActionButton: _creates.isEmpty
          ? null
          : FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: Text(_creates.length == 1 ? MUi.str(_creates.first['label']) : 'New'),
              onPressed: () async {
                if (_creates.length == 1) return _openCreate(_creates.first as Map);
                final c = await showModalBottomSheet<Map>(
                  context: context,
                  builder: (ctx) => SafeArea(
                    child: ListView(shrinkWrap: true, children: [
                      for (final c in _creates)
                        ListTile(leading: const Icon(Icons.add), title: Text(MUi.str((c as Map)['label'])), onTap: () => Navigator.pop(ctx, c)),
                    ]),
                  ),
                );
                if (c != null) _openCreate(c);
              },
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: 'Search',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(icon: const Icon(Icons.clear), onPressed: () {
                        _search.clear();
                        _reload();
                      }),
              ),
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 400), _reload);
              },
            ),
          ),
          if (_filterDefs.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final f in _filterDefs)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(_filterText(f as Map), style: const TextStyle(fontSize: 12)),
                        selected: (_filters[MUi.str(f['name'])] ?? '').isNotEmpty,
                        onSelected: (_) => _pickFilter(f),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_error != null && _rows.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _reload, child: const Text('Retry')),
          ]),
        ),
      );
    }
    if (_rows.isEmpty && _loading) return const Center(child: CircularProgressIndicator());
    if (_rows.isEmpty) return const Center(child: Text('Nothing here yet.'));
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
        itemCount: _rows.length + 1,
        itemBuilder: (context, i) {
          if (i == _rows.length) {
            return Padding(
              padding: const EdgeInsets.all(12),
              child: Center(
                child: _loading ? const CircularProgressIndicator() : Text('$_total record${_total == 1 ? '' : 's'}', style: const TextStyle(color: Colors.black45, fontSize: 12)),
              ),
            );
          }
          final r = _rows[i];
          final subtitle = MUi.str(r['subtitle']);
          final meta = MUi.str(r['meta']);
          final amount = MUi.str(r['amount']);
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Row(children: [
                Expanded(child: Text(MUi.str(r['title']), style: const TextStyle(fontWeight: FontWeight.w600))),
                MUi.status(r['status']?.toString(), r['status_color']?.toString()),
              ]),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (subtitle.isNotEmpty) Text(subtitle),
                  if (meta.isNotEmpty || amount.isNotEmpty)
                    Row(children: [
                      Expanded(child: Text(meta, style: const TextStyle(fontSize: 12, color: Colors.black45))),
                      if (amount.isNotEmpty) Text(amount, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black87)),
                    ]),
                ],
              ),
              onTap: !_hasDetail || r['id'] == null
                  ? null
                  : () async {
                      await Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => RecordScreen(module: MUi.str(r['module']).isEmpty ? widget.module : MUi.str(r['module']), id: int.parse(MUi.str(r['id'])), title: MUi.str(r['title'])),
                      ));
                      _reload();
                    },
            ),
          );
        },
      ),
    );
  }
}
