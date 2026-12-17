import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/mobile_service.dart';

/// Shared pieces for the server-driven screens.
class MUi {
  static const Map<String, IconData> icons = {
    'factory': Icons.factory,
    'groups': Icons.groups,
    'people': Icons.people,
    'support_agent': Icons.support_agent,
    'place': Icons.place,
    'category': Icons.category,
    'label': Icons.label,
    'straighten': Icons.straighten,
    'inventory': Icons.inventory_2,
    'build': Icons.build,
    'price': Icons.price_change,
    'gavel': Icons.gavel,
    'cart': Icons.shopping_cart,
    'report': Icons.report_problem,
    'edit_note': Icons.edit_note,
    'shipping': Icons.local_shipping,
    'fact_check': Icons.fact_check,
    'move_to_inbox': Icons.move_to_inbox,
    'receipt': Icons.receipt_long,
    'science': Icons.science,
    'replay': Icons.replay,
    'return': Icons.assignment_return,
    'precision': Icons.precision_manufacturing,
    'content_cut': Icons.content_cut,
    'tune': Icons.tune,
    'warehouse': Icons.warehouse,
    'output': Icons.output,
    'swap': Icons.swap_horiz,
    'logout': Icons.logout,
    'work': Icons.work,
    'sell': Icons.sell,
    'request_quote': Icons.request_quote,
    'payments': Icons.payments,
    'undo': Icons.undo,
    'trending': Icons.trending_up,
    'cheque': Icons.receipt,
    'statement': Icons.menu_book,
    'wallet': Icons.account_balance_wallet,
    'account_tree': Icons.account_tree,
    'percent': Icons.percent,
    'admin': Icons.admin_panel_settings,
    'person': Icons.person,
    'bar_chart': Icons.bar_chart,
    'description': Icons.description,
    'layers': Icons.layers,
    'folder': Icons.folder,
    'shopping_cart': Icons.shopping_cart,
    'inventory_2': Icons.inventory_2,
    'autorenew': Icons.autorenew,
    'outbox': Icons.outbox,
    'precision_manufacturing': Icons.precision_manufacturing,
    'local_shipping': Icons.local_shipping,
    'door_front': Icons.door_front_door,
    'cut': Icons.cut,
    'assignment': Icons.assignment,
    'point_of_sale': Icons.point_of_sale,
    'assignment_return': Icons.assignment_return,
    'receipt_long': Icons.receipt_long,
    'account_balance': Icons.account_balance,
    'summarize': Icons.summarize,
    'menu_book': Icons.menu_book,
  };

  static IconData icon(String? name) => icons[name] ?? Icons.folder;

  static Color color(String? name) {
    switch (name) {
      case 'green':
        return Colors.green.shade700;
      case 'blue':
        return Colors.blue.shade700;
      case 'orange':
        return Colors.orange.shade800;
      case 'red':
        return Colors.red.shade700;
      case 'purple':
        return Colors.purple.shade700;
      default:
        return Colors.blueGrey;
    }
  }

  static Widget status(String? text, String? colorName) {
    if (text == null || text.isEmpty) return const SizedBox.shrink();
    final c = color(colorName);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
      child: Text(text, style: TextStyle(fontSize: 11, color: c, fontWeight: FontWeight.w600)),
    );
  }

  static void toast(BuildContext context, String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? Colors.red.shade700 : null,
      duration: Duration(seconds: error ? 5 : 3),
    ));
  }

  static Future<bool> confirm(BuildContext context, String text) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Yes')),
        ],
      ),
    );
    return ok == true;
  }

  /// Opens a print / export of the web app in the browser.
  static Future<void> openFile(BuildContext context, String route, Map<String, String> params) async {
    try {
      final url = await MobileService.fileLink(route, params);
      final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) toast(context, 'Could not open the document.', error: true);
    } catch (e) {
      if (context.mounted) toast(context, e.toString(), error: true);
    }
  }

  static String str(dynamic v) {
    if (v == null) return '';
    if (v is double && v.isFinite && v == v.truncateToDouble()) return v.toInt().toString(); // 2500.0 → 2500
    return v.toString();
  }
}

/// Renders the sections of a record page: fields, tables, text and links.
class MSections extends StatelessWidget {
  final List sections;
  /// id 0 = a module's list (with the link's 'filters'), not one record
  final void Function(String module, int id, Map<String, dynamic> link)? onLink;
  const MSections({super.key, required this.sections, this.onLink});

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (final raw in sections) {
      final s = Map<String, dynamic>.from(raw as Map);
      final title = s['title']?.toString();
      Widget body;
      switch (s['type']) {
        case 'fields':
          final items = (s['items'] as List?) ?? [];
          if (items.isEmpty) continue;
          body = Column(
            children: items.map((it) {
              final m = Map<String, dynamic>.from(it as Map);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 130, child: Text(MUi.str(m['label']), style: const TextStyle(color: Colors.black54, fontSize: 13))),
                    Expanded(child: SelectableText(MUi.str(m['value']), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
                  ],
                ),
              );
            }).toList(),
          );
          break;
        case 'table':
          body = _table(s);
          break;
        case 'text':
          if (MUi.str(s['text']).isEmpty) continue;
          body = SelectableText(MUi.str(s['text']), style: const TextStyle(fontSize: 13));
          break;
        case 'links':
          final items = (s['items'] as List?) ?? [];
          if (items.isEmpty) continue;
          body = Column(
            children: items.map((it) {
              final m = Map<String, dynamic>.from(it as Map);
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(MUi.str(m['label']), style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.indigo)),
                subtitle: MUi.str(m['subtitle']).isEmpty ? null : Text(MUi.str(m['subtitle'])),
                trailing: const Icon(Icons.chevron_right),
                onTap: onLink == null ? null : () => onLink!(MUi.str(m['module']), int.tryParse(MUi.str(m['id'])) ?? 0, m),
              );
            }).toList(),
          );
          break;
        default:
          continue;
      }
      children.add(Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null && title.isNotEmpty) ...[
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
              ],
              body,
            ],
          ),
        ),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }

  Widget _table(Map<String, dynamic> s) {
    final cols = ((s['columns'] as List?) ?? []).map((c) => Map<String, dynamic>.from(c as Map)).toList();
    final rows = ((s['rows'] as List?) ?? []).map((r) => (r as List).map(MUi.str).toList()).toList();
    final footer = s['footer'] is List ? (s['footer'] as List).map(MUi.str).toList() : null;
    if (rows.isEmpty) return const Text('Nothing yet.', style: TextStyle(color: Colors.black45));
    bool right(int i) => i < cols.length && cols[i]['align'] == 'right';
    DataCell cell(String v, int i, {bool bold = false}) => DataCell(Align(
          alignment: right(i) ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(v, style: TextStyle(fontSize: 12, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
        ));
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowHeight: 34,
        dataRowMinHeight: 30,
        dataRowMaxHeight: 52,
        columnSpacing: 18,
        horizontalMargin: 4,
        headingTextStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87),
        columns: [for (var i = 0; i < cols.length; i++) DataColumn(label: Text(MUi.str(cols[i]['label'])), numeric: right(i))],
        rows: [
          for (final r in rows)
            DataRow(cells: [for (var i = 0; i < cols.length; i++) cell(i < r.length ? r[i] : '', i)]),
          if (footer != null)
            DataRow(
              color: WidgetStateProperty.all(Colors.grey.shade100),
              cells: [for (var i = 0; i < cols.length; i++) cell(i < footer.length ? footer[i] : '', i, bold: true)],
            ),
        ],
      ),
    );
  }
}
