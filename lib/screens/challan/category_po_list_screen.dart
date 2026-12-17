import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/challan_service.dart';
import '../../services/api_client.dart';
import 'challan_items_screen.dart';
import 'challan_direct_screen.dart';

class CategoryPoListScreen extends StatefulWidget {
  final CategoryOption category;
  const CategoryPoListScreen({super.key, required this.category});
  @override
  State<CategoryPoListScreen> createState() => _CategoryPoListScreenState();
}

class _CategoryPoListScreenState extends State<CategoryPoListScreen> {
  late Future<List<VendorPoGroup>> _future;

  @override
  void initState() {
    super.initState();
    _future = ChallanService.categoryPos(widget.category.id);
  }

  void _refresh() => setState(() => _future = ChallanService.categoryPos(widget.category.id));

  Color _statusColor(String s) {
    switch (s) {
      case 'Approved': return Colors.green;
      case 'Issued': return Colors.blue;
      case 'PartiallyReceived': return Colors.orange;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.category.name)),
      bottomNavigationBar: widget.category.isPurchasing
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChallanDirectScreen(category: widget.category))),
                  child: const Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('Without PO', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    Text('بغیر PO کے خریداری', textDirection: TextDirection.rtl, style: TextStyle(fontSize: 17)),
                  ]),
                ),
              ),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async => _refresh(),
        child: FutureBuilder<List<VendorPoGroup>>(
          future: _future,
          builder: (context, snap) {
            if (snap.hasError) {
              final msg = snap.error is ApiException ? (snap.error as ApiException).message : 'Could not load purchase orders.';
              return ListView(children: [
                const SizedBox(height: 120),
                Center(child: Text(msg)),
                Center(child: TextButton(onPressed: _refresh, child: const Text('Retry'))),
              ]);
            }
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final groups = snap.data!;
            if (groups.isEmpty) {
              return ListView(children: const [SizedBox(height: 120), Center(child: Text('No open purchase orders in this category.'))]);
            }
            return ListView(
              padding: const EdgeInsets.all(12),
              children: groups.expand((g) => [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
                  child: Row(children: [
                    const Icon(Icons.storefront, size: 18, color: Colors.indigo),
                    const SizedBox(width: 6),
                    Expanded(child: Text(g.vendorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
                    Text('${g.pos.length} PO', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  ]),
                ),
                ...g.pos.map((po) => Card(
                      color: po.selectable ? Colors.white : Colors.grey.shade100,
                      child: ListTile(
                        title: Text(po.orderNo, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${po.type.toUpperCase()} • ${po.orderDate}', style: const TextStyle(fontSize: 12)),
                          if (po.itemsSummary.isNotEmpty)
                            Text(po.itemsSummary, style: const TextStyle(fontSize: 12, color: Colors.black87)),
                          if (po.status == 'Pending')
                            Text('Incharge: ${po.inchargeNames.isEmpty ? 'Not assigned' : po.inchargeNames.join(', ')}',
                                style: const TextStyle(fontSize: 12, color: Colors.deepOrange, fontWeight: FontWeight.w600)),
                          if (po.note != null) Text(po.note!, style: const TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic)),
                        ]),
                        trailing: Chip(
                          label: Text(po.status == 'PartiallyReceived' ? 'Partial' : po.status, style: const TextStyle(fontSize: 11, color: Colors.white)),
                          backgroundColor: _statusColor(po.status),
                        ),
                        onTap: po.selectable
                            ? () => Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => ChallanItemsScreen(poId: po.id, orderNo: po.orderNo, vendorName: g.vendorName)))
                            : null,
                      ),
                    )),
              ]).toList(),
            );
          },
        ),
      ),
    );
  }
}