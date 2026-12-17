import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/api_client.dart';
import '../../services/mobile_service.dart';
import 'm_widgets.dart';

/// Any form of any module, built from the server's description. Saving posts to the same web route the web form
/// uses, so validation and business rules are the web app's. Pops with the server's result map on success.
///
/// Field types: text, email, phone, password, textarea, number, date, select, multiselect, checkbox, file, info, hidden,
/// heading, lines. Inside lines a select may take its choices per row (options_from: row key).
/// A field with `reload: true` reloads the form when it changes (e.g. picking a PO fills its lines).
class MFormScreen extends StatefulWidget {
  final String module;
  final String form;
  final Map<String, String> ctx;
  const MFormScreen({super.key, required this.module, required this.form, this.ctx = const {}});
  @override
  State<MFormScreen> createState() => _MFormScreenState();
}

class _MFormScreenState extends State<MFormScreen> {
  Map<String, dynamic>? _def;
  final Map<String, dynamic> _values = {};
  final Set<String> _touched = {};
  final Map<String, List<String>> _files = {};
  Map<String, dynamic> _errors = {};
  late Map<String, String> _ctx;
  String? _loadError;
  bool _saving = false;
  bool _reloading = false;
  int _gen = 0; // bumps on every (re)load so text fields pick up new values

  @override
  void initState() {
    super.initState();
    _ctx = Map<String, String>.from(widget.ctx);
    _load(first: true);
  }

  List<Map<String, dynamic>> get _fields =>
      ((_def?['fields'] as List?) ?? []).map((f) => Map<String, dynamic>.from(f as Map)).toList();

  Future<void> _load({bool first = false}) async {
    setState(() {
      _loadError = null;
      _reloading = !first;
    });
    try {
      final d = await MobileService.form(widget.module, widget.form, _ctx);
      final server = Map<String, dynamic>.from((d['values'] as Map?) ?? {});
      final fields = ((d['fields'] as List?) ?? []).map((f) => Map<String, dynamic>.from(f as Map)).toList();
      final lineNames = fields.where((f) => f['type'] == 'lines').map((f) => MUi.str(f['name'])).toSet();
      setState(() {
        _def = d;
        server.forEach((k, v) {
          if (first || lineNames.contains(k) || !_touched.contains(k)) _values[k] = v;
        });
        for (final f in fields) {
          if (f['type'] == 'lines' && server[f['name']] == null && (first || !_values.containsKey(f['name']))) {
            _values[MUi.str(f['name'])] = [];
          }
        }
        _gen++;
      });
    } on ApiException catch (e) {
      setState(() => _loadError = e.message);
    } catch (e) {
      setState(() => _loadError = e.toString());
    }
    if (mounted) setState(() => _reloading = false);
  }

  void _set(String name, dynamic v, {bool reload = false}) {
    setState(() {
      _values[name] = v;
      _touched.add(name);
      _errors.remove(name);
    });
    if (reload) {
      _ctx[name] = v is List ? v.map(MUi.str).join(',') : MUi.str(v);
      _ctx['_changed'] = name; // lets the server refill lines only when their source changed
      _load();
    }
  }

  bool _visible(Map<String, dynamic> f, [Map<String, dynamic>? scope]) {
    final cond = f['show_if'];
    if (cond is! Map) return true;
    final v = MUi.str((scope ?? _values)[cond['field']] ?? _values[cond['field']]);
    final list = ((cond['in'] as List?) ?? []).map(MUi.str).toList();
    final not = ((cond['not_in'] as List?) ?? []).map(MUi.str).toList();
    if (list.isNotEmpty && !list.contains(v)) return false;
    if (not.isNotEmpty && not.contains(v)) return false;
    if (cond['filled'] == true && v.isEmpty) return false;
    return true;
  }

  bool _checkRequired() {
    final missing = <String>[];
    for (final f in _fields) {
      if (f['required'] == true && _visible(f) && f['type'] != 'lines' && f['type'] != 'file') {
        final v = _values[f['name']];
        if (v is List ? v.isEmpty : MUi.str(v).trim().isEmpty) missing.add(MUi.str(f['label']));
      }
    }
    if (missing.isNotEmpty) {
      MUi.toast(context, 'Please fill: ${missing.join(', ')}', error: true);
      return false;
    }
    return true;
  }

  Map<String, dynamic> _payload([Map<String, dynamic>? extra]) {
    final payload = <String, dynamic>{};
    for (final f in _fields) {
      final name = MUi.str(f['name']);
      if (name.isEmpty || f['type'] == 'info' || f['type'] == 'file') continue;
      if (!_visible(f) && f['type'] != 'hidden') continue;
      _put(payload, name, _clean(_values[name]));
    }
    // values the server sent that have no input (hidden context) go back too
    final serverVals = Map<String, dynamic>.from((_def?['values'] as Map?) ?? {});
    serverVals.forEach((k, v) {
      if (!payload.containsKey(k) && !_fields.any((f) => f['name'] == k)) payload[k] = _clean(v);
    });
    if (extra != null) payload.addAll(extra);
    return payload;
  }

  Future<void> _save([Map<String, dynamic>? extra]) async {
    FocusScope.of(context).unfocus();
    if (!_checkRequired()) return;
    final confirm = MUi.str(_def?['confirm']);
    if (confirm.isNotEmpty && !await MUi.confirm(context, confirm)) return;
    setState(() {
      _saving = true;
      _errors = {};
    });
    try {
      final payload = _payload(extra);
      final files = <String, List<String>>{};
      _files.forEach((k, v) {
        if (v.isEmpty) return;
        final def = _fields.firstWhere((f) => f['name'] == k, orElse: () => <String, dynamic>{});
        files[def['multiple'] == true ? '$k[]' : k] = v; // web inputs like attachments[]
      });
      final res = await MobileService.submit(widget.module, widget.form, _ctx, payload, files);
      if (mounted) Navigator.of(context).pop(res);
    } on ApiException catch (e) {
      setState(() => _errors = e.errors ?? {});
      if (mounted) MUi.toast(context, e.message, error: true);
    } catch (e) {
      if (mounted) MUi.toast(context, e.toString(), error: true);
    }
    if (mounted) setState(() => _saving = false);
  }

  /// Server-side calculation of the current values (e.g. a weaving PO's formula preview), shown in a sheet.
  Future<void> _preview() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final res = await MobileService.preview(widget.module, widget.form, _ctx, _payload());
      if (!mounted) return;
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (c) => SafeArea(
          child: SizedBox(
            height: MediaQuery.of(c).size.height * 0.8,
            child: ListView(padding: const EdgeInsets.all(12), children: [
              Text(MUi.str(res['title']).isEmpty ? 'Preview' : MUi.str(res['title']), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              MSections(sections: (res['sections'] as List?) ?? []),
            ]),
          ),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) MUi.toast(context, e.message, error: true);
    } catch (e) {
      if (mounted) MUi.toast(context, e.toString(), error: true);
    }
    if (mounted) setState(() => _saving = false);
  }

  Widget _bottomBar(Map<String, dynamic> d) {
    final busy = _saving || _reloading;
    final buttons = ((d['buttons'] as List?) ?? []).map((b) => Map<String, dynamic>.from(b as Map)).toList();
    final children = <Widget>[];
    if (d['preview'] == true) {
      children.add(Expanded(child: OutlinedButton(onPressed: busy ? null : _preview, child: const Text('Preview'))));
    }
    if (buttons.isEmpty) {
      children.add(Expanded(
        flex: 2,
        child: ElevatedButton(
          onPressed: busy ? null : () => _save(),
          child: _saving
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(MUi.str(d['submit_label']).isEmpty ? 'Save' : MUi.str(d['submit_label'])),
        ),
      ));
    } else {
      for (final b in buttons) {
        final extra = Map<String, dynamic>.from((b['values'] as Map?) ?? {});
        final primary = b['primary'] == true;
        final label = Text(MUi.str(b['label']), textAlign: TextAlign.center);
        children.add(Expanded(
          flex: 2,
          child: primary
              ? ElevatedButton(onPressed: busy ? null : () => _save(extra), child: label)
              : OutlinedButton(onPressed: busy ? null : () => _save(extra), child: label),
        ));
      }
    }
    final spaced = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) spaced.add(const SizedBox(width: 8));
      spaced.add(children[i]);
    }
    return SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(14, 6, 14, 10), child: Row(children: spaced)));
  }

  /// "attributes.color" is sent as {"attributes": {"color": ...}}, like the web form's attributes[color].
  void _put(Map<String, dynamic> out, String name, dynamic v) {
    final parts = name.split('.');
    if (parts.length == 1) {
      out[name] = v;
      return;
    }
    Map<String, dynamic> cur = out;
    for (var i = 0; i < parts.length - 1; i++) {
      final next = cur[parts[i]];
      if (next is Map<String, dynamic>) {
        cur = next;
      } else {
        final m = <String, dynamic>{};
        cur[parts[i]] = m;
        cur = m;
      }
    }
    cur[parts.last] = v;
  }

  dynamic _clean(dynamic v) {
    if (v is List) {
      return v.map((e) {
        if (e is Map) {
          final m = <String, dynamic>{};
          e.forEach((k, val) {
            if (!MUi.str(k).startsWith('_')) m[MUi.str(k)] = _clean(val);
          });
          return m;
        }
        return _clean(e);
      }).toList();
    }
    if (v is bool) return v ? 1 : 0;
    return v;
  }

  String? _err(String name) {
    final e = _errors[name];
    if (e is List && e.isNotEmpty) return MUi.str(e.first);
    if (e != null) return MUi.str(e);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final d = _def;
    return Scaffold(
      appBar: AppBar(title: Text(d == null ? 'Loading…' : MUi.str(d['title']))),
      body: d == null
          ? Center(
              child: _loadError == null
                  ? const CircularProgressIndicator()
                  : Padding(padding: const EdgeInsets.all(24), child: Text(_loadError!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red))),
            )
          : Stack(children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 100),
                children: [
                  if (MUi.str(d['notes']).isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
                      child: Text(MUi.str(d['notes']), style: const TextStyle(fontSize: 13)),
                    ),
                  if (_errors.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
                      child: Text(
                        _errors.values.map((e) => e is List ? e.map(MUi.str).join('\n') : MUi.str(e)).join('\n'),
                        style: TextStyle(color: Colors.red.shade800, fontSize: 13),
                      ),
                    ),
                  for (final f in _fields)
                    if (_visible(f)) _field(f),
                ],
              ),
              if (_reloading) const LinearProgressIndicator(),
            ]),
      bottomNavigationBar: d == null ? null : _bottomBar(d),
    );
  }

  Widget _field(Map<String, dynamic> f) {
    final name = MUi.str(f['name']);
    switch (f['type']) {
      case 'hidden':
        return const SizedBox.shrink();
      case 'heading':
        return Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 6),
          child: Text(MUi.str(f['label']), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.indigo)),
        );
      case 'lines':
        return _lines(f);
      case 'file':
        return _filePicker(f);
      default:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: MInput(
            key: ValueKey('$name-$_gen'),
            field: f,
            value: _values[name],
            error: _err(name),
            onChanged: (v) => _set(name, v, reload: f['reload'] == true),
          ),
        );
    }
  }

  Widget _filePicker(Map<String, dynamic> f) {
    final name = MUi.str(f['name']);
    final list = _files[name] ?? [];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(MUi.str(f['label']), style: const TextStyle(fontSize: 13, color: Colors.black54)),
        const SizedBox(height: 4),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (var i = 0; i < list.length; i++)
            Chip(
              label: Text(list[i].split('/').last, style: const TextStyle(fontSize: 11)),
              onDeleted: () => setState(() => list.removeAt(i)),
            ),
          ActionChip(
            avatar: const Icon(Icons.photo_camera, size: 18),
            label: const Text('Camera'),
            onPressed: () async {
              final x = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70);
              if (x != null) setState(() => _files[name] = [...list, x.path]);
            },
          ),
          ActionChip(
            avatar: const Icon(Icons.photo_library, size: 18),
            label: const Text('Gallery'),
            onPressed: () async {
              final xs = await ImagePicker().pickMultiImage(imageQuality: 70);
              if (xs.isNotEmpty) setState(() => _files[name] = [...list, ...xs.map((x) => x.path)]);
            },
          ),
        ]),
        if (_err(name) != null) Text(_err(name)!, style: TextStyle(color: Colors.red.shade700, fontSize: 12)),
      ]),
    );
  }

  Widget _lines(Map<String, dynamic> f) {
    final name = MUi.str(f['name']);
    final cols = ((f['fields'] as List?) ?? []).map((c) => Map<String, dynamic>.from(c as Map)).toList();
    final raw = _values[name];
    final rows = <Map<String, dynamic>>[];
    if (raw is List) {
      for (final r in raw) {
        rows.add(r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{});
      }
    }
    _values[name] = rows;
    final canAdd = f['add'] != false;
    final canRemove = f['remove'] != false;
    final titleKey = MUi.str(f['title_field']);
    void addRow() {
      final blank = <String, dynamic>{};
      for (final c in cols) {
        if (c['default'] != null) blank[MUi.str(c['name'])] = c['default'];
      }
      setState(() {
        rows.add(blank);
        _touched.add(name);
      });
    }
    if (rows.isEmpty && (f['min'] as num? ?? 0) > 0 && canAdd) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && (_values[name] as List).isEmpty) addRow();
      });
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(MUi.str(f['label']), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
          Text('${rows.length} line${rows.length == 1 ? '' : 's'}', style: const TextStyle(color: Colors.black45, fontSize: 12)),
        ]),
        if (MUi.str(f['help']).isNotEmpty) Text(MUi.str(f['help']), style: const TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 6),
        for (var i = 0; i < rows.length; i++)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 4, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(
                    child: Text(
                      titleKey.isNotEmpty && MUi.str(rows[i][titleKey]).isNotEmpty ? MUi.str(rows[i][titleKey]) : 'Line ${i + 1}',
                      style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.indigo),
                    ),
                  ),
                  if (canRemove)
                    IconButton(
                      icon: Icon(Icons.close, color: Colors.red.shade400, size: 20),
                      onPressed: () => setState(() {
                        rows.removeAt(i);
                        _touched.add(name);
                      }),
                    ),
                ]),
                for (final c in cols)
                  if (_visible(c, rows[i]))
                    if (c['type'] == 'info')
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6, right: 8),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          SizedBox(width: 110, child: Text(MUi.str(c['label']), style: const TextStyle(fontSize: 12, color: Colors.black54))),
                          Expanded(child: Text(MUi.str(rows[i][c['name']] ?? c['value']), style: const TextStyle(fontSize: 13))),
                        ]),
                      )
                    else if (c['type'] != 'hidden')
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8, right: 8),
                        child: MInput(
                          key: ValueKey('$name-$i-${c['name']}-$_gen-${rows.length}'),
                          // per-row choices (e.g. the lots of this line's product) come in the row under options_from
                          field: c['options_from'] != null && rows[i][c['options_from']] is List
                              ? {...c, 'options': rows[i][c['options_from']]}
                              : c,
                          value: rows[i][c['name']],
                          dense: true,
                          error: _err('$name.$i.${c['name']}'),
                          onChanged: (v) {
                            rows[i][MUi.str(c['name'])] = v;
                            _touched.add(name);
                            // pickers show the parent's value, so redraw the line (text fields keep their own text)
                            if (c['affects'] == true || const ['select', 'multiselect', 'checkbox'].contains(c['type'])) setState(() {});
                          },
                        ),
                      ),
              ]),
            ),
          ),
        if (canAdd)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(onPressed: addRow, icon: const Icon(Icons.add), label: Text(MUi.str(f['add_label']).isEmpty ? 'Add line' : MUi.str(f['add_label']))),
          ),
      ]),
    );
  }
}

/// One input of a server-described form.
class MInput extends StatefulWidget {
  final Map<String, dynamic> field;
  final dynamic value;
  final String? error;
  final bool dense;
  final ValueChanged<dynamic> onChanged;
  const MInput({super.key, required this.field, required this.value, required this.onChanged, this.error, this.dense = false});
  @override
  State<MInput> createState() => _MInputState();
}

class _MInputState extends State<MInput> {
  late final TextEditingController _ctrl = TextEditingController(text: MUi.str(widget.value));
  List<Map<String, dynamic>>? _remote; // options loaded from options_source
  bool _loadingOpts = false;

  Map<String, dynamic> get f => widget.field;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _options =>
      _remote ?? ((f['options'] as List?) ?? []).map((o) => Map<String, dynamic>.from(o as Map)).toList();

  InputDecoration _dec() => InputDecoration(
        labelText: '${f['label']}${f['required'] == true ? ' *' : ''}',
        helperText: MUi.str(f['help']).isEmpty ? null : MUi.str(f['help']),
        errorText: widget.error,
        isDense: widget.dense,
        suffixText: MUi.str(f['suffix']).isEmpty ? null : MUi.str(f['suffix']),
      );

  @override
  Widget build(BuildContext context) {
    final readOnly = f['readonly'] == true;
    switch (f['type']) {
      case 'info':
        return InputDecorator(decoration: _dec(), child: Text(MUi.str(widget.value ?? f['value'])));
      case 'checkbox':
        final on = ['1', 'true', 'on', 'yes'].contains(MUi.str(widget.value).toLowerCase());
        return CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          dense: widget.dense,
          title: Text(MUi.str(f['label'])),
          subtitle: MUi.str(f['help']).isEmpty ? null : Text(MUi.str(f['help'])),
          value: on,
          controlAffinity: ListTileControlAffinity.leading,
          onChanged: readOnly ? null : (v) => setState(() => widget.onChanged(v == true ? '1' : '0')),
        );
      case 'date':
        return TextField(
          controller: _ctrl,
          readOnly: true,
          decoration: _dec().copyWith(suffixIcon: const Icon(Icons.calendar_today, size: 18)),
          onTap: readOnly
              ? null
              : () async {
                  final now = DateTime.now();
                  final cur = DateTime.tryParse(_ctrl.text) ?? now;
                  final d = await showDatePicker(context: context, initialDate: cur, firstDate: DateTime(2015), lastDate: DateTime(now.year + 5));
                  if (d == null) return;
                  final s = d.toIso8601String().substring(0, 10);
                  _ctrl.text = s;
                  widget.onChanged(s);
                },
        );
      case 'select':
        return _select(readOnly);
      case 'multiselect':
        return _multi(readOnly);
      default:
        final type = MUi.str(f['type']);
        return TextField(
          controller: _ctrl,
          readOnly: readOnly,
          obscureText: type == 'password',
          maxLines: type == 'textarea' ? 3 : 1,
          keyboardType: type == 'number'
              ? const TextInputType.numberWithOptions(decimal: true, signed: true)
              : type == 'phone'
                  ? TextInputType.phone
                  : type == 'email'
                      ? TextInputType.emailAddress
                      : TextInputType.text,
          decoration: _dec(),
          onChanged: widget.onChanged,
        );
    }
  }

  String _labelOf(String v) {
    for (final o in _options) {
      if (MUi.str(o['value']) == v) return MUi.str(o['label']);
    }
    final known = MUi.str(f['value_label']);
    return known.isNotEmpty ? known : v;
  }

  Future<void> _loadRemote() async {
    final src = f['options_source'];
    if (src is! Map) return;
    setState(() => _loadingOpts = true);
    try {
      final params = <String, String>{};
      ((src['params'] as Map?) ?? {}).forEach((k, v) => params['$k'] = '$v');
      final data = await MobileService.options(MUi.str(src['route']), params);
      dynamic list = data;
      final path = MUi.str(src['path']);
      if (path.isNotEmpty && data is Map) list = data[path];
      final vk = MUi.str(src['value']).isEmpty ? 'id' : MUi.str(src['value']);
      final lk = MUi.str(src['label']).isEmpty ? 'name' : MUi.str(src['label']);
      _remote = ((list as List?) ?? []).map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        return {'value': m[vk], 'label': m[lk] ?? m[vk]};
      }).toList();
    } catch (e) {
      if (mounted) MUi.toast(context, e.toString(), error: true);
    }
    if (mounted) setState(() => _loadingOpts = false);
  }

  List<String> get _multiValues {
    final v = widget.value;
    if (v is List) return v.map(MUi.str).toList();
    if (v == null || MUi.str(v).isEmpty) return [];
    return MUi.str(v).split(',');
  }

  Widget _multi(bool readOnly) {
    final vals = _multiValues;
    final labels = vals.map(_labelOf).toList();
    return InkWell(
      onTap: readOnly
          ? null
          : () async {
              final picked = await showModalBottomSheet<List<String>>(
                context: context,
                isScrollControlled: true,
                builder: (c) => _MultiSheet(title: MUi.str(f['label']), options: _options, selected: vals, grouped: f['grouped'] == true),
              );
              if (picked == null) return;
              setState(() {});
              widget.onChanged(picked);
            },
      child: InputDecorator(
        decoration: _dec().copyWith(suffixIcon: const Icon(Icons.arrow_drop_down)),
        isEmpty: vals.isEmpty,
        child: Text(vals.length > 4 ? '${vals.length} selected' : labels.join(', '), maxLines: 3, overflow: TextOverflow.ellipsis),
      ),
    );
  }

  Widget _select(bool readOnly) {
    final v = MUi.str(widget.value);
    return InkWell(
      onTap: readOnly
          ? null
          : () async {
              if (f['options_source'] is Map && _remote == null) await _loadRemote();
              if (!mounted) return;
              final picked = await showModalBottomSheet<String>(
                context: context,
                isScrollControlled: true,
                builder: (c) => _OptionSheet(title: MUi.str(f['label']), options: _options, selected: v, allowClear: f['required'] != true),
              );
              if (picked == null) return;
              setState(() {});
              widget.onChanged(picked);
            },
      child: InputDecorator(
        decoration: _dec().copyWith(suffixIcon: _loadingOpts ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))) : const Icon(Icons.arrow_drop_down)),
        isEmpty: v.isEmpty,
        child: Text(v.isEmpty ? '' : _labelOf(v), maxLines: 2, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

class _OptionSheet extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> options;
  final String selected;
  final bool allowClear;
  const _OptionSheet({required this.title, required this.options, required this.selected, required this.allowClear});
  @override
  State<_OptionSheet> createState() => _OptionSheetState();
}

class _OptionSheetState extends State<_OptionSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final list = widget.options.where((o) => q.isEmpty || MUi.str(o['label']).toLowerCase().contains(q)).toList();
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          if (widget.options.length > 7)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextField(
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Search', prefixIcon: Icon(Icons.search), isDense: true),
                onChanged: (v) => setState(() => _q = v),
              ),
            ),
          Expanded(
            child: ListView(children: [
              if (widget.allowClear) ListTile(title: const Text('— None —', style: TextStyle(color: Colors.black45)), onTap: () => Navigator.pop(context, '')),
              for (final o in list)
                ListTile(
                  title: Text(MUi.str(o['label'])),
                  subtitle: MUi.str(o['hint']).isEmpty ? null : Text(MUi.str(o['hint'])),
                  trailing: MUi.str(o['value']) == widget.selected ? const Icon(Icons.check, color: Colors.indigo) : null,
                  onTap: () => Navigator.pop(context, MUi.str(o['value'])),
                ),
              if (list.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No matches.'))),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Pick several options (e.g. a role's permissions). With `grouped`, options named "module.action" are grouped by module.
class _MultiSheet extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> options;
  final List<String> selected;
  final bool grouped;
  const _MultiSheet({required this.title, required this.options, required this.selected, this.grouped = false});
  @override
  State<_MultiSheet> createState() => _MultiSheetState();
}

class _MultiSheetState extends State<_MultiSheet> {
  late final Set<String> _sel = widget.selected.toSet();
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final list = widget.options.where((o) => q.isEmpty || MUi.str(o['label']).toLowerCase().contains(q)).toList();
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final o in list) {
      final label = MUi.str(o['label']);
      final g = widget.grouped && label.contains('.') ? label.split('.').first : '';
      groups.putIfAbsent(g, () => []).add(o);
    }
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(children: [
              Expanded(child: Text('${widget.title} (${_sel.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
              TextButton(onPressed: () => Navigator.pop(context, _sel.toList()), child: const Text('Done')),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              decoration: const InputDecoration(hintText: 'Search', prefixIcon: Icon(Icons.search), isDense: true),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          Expanded(
            child: ListView(children: [
              for (final e in groups.entries) ...[
                if (e.key.isNotEmpty)
                  CheckboxListTile(
                    dense: true,
                    title: Text(e.key.replaceAll('_', ' ').toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    value: e.value.every((o) => _sel.contains(MUi.str(o['value']))),
                    onChanged: (v) => setState(() {
                      for (final o in e.value) {
                        v == true ? _sel.add(MUi.str(o['value'])) : _sel.remove(MUi.str(o['value']));
                      }
                    }),
                  ),
                for (final o in e.value)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.only(left: e.key.isEmpty ? 16 : 36, right: 16),
                    title: Text(e.key.isEmpty ? MUi.str(o['label']) : MUi.str(o['label']).substring(e.key.length + 1)),
                    value: _sel.contains(MUi.str(o['value'])),
                    onChanged: (v) => setState(() => v == true ? _sel.add(MUi.str(o['value'])) : _sel.remove(MUi.str(o['value']))),
                  ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}
