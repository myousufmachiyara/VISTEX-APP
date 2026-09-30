import 'package:flutter/material.dart';
import '../../services/po_service.dart';

class PoDetailScreen extends StatefulWidget {
  final int id;
  const PoDetailScreen({super.key, required this.id});
  @override
  State<PoDetailScreen> createState() => _PoDetailScreenState();
}

class _PoDetailScreenState extends State<PoDetailScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() { super.initState(); _future = PoService.detail(widget.id); }

  String _fmt(dynamic v) => v == null ? '—' : v.toString();
  String _rs(dynamic v) => v == null ? '—' : 'Rs. ${v.toString()}';
  double _numVal(dynamic v) => double.tryParse(v?.toString() ?? '') ?? 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PO Detail')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final po = snapshot.data!;
          final isWeaving = po['type'] == 'weaving';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(po['order_no'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  Chip(label: Text(po['status'], style: const TextStyle(fontSize: 11, color: Colors.white)),
                      backgroundColor: Colors.indigo),
                ],
              ),
              const SizedBox(height: 4),
              Text('Rev ${po['revision_no']}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
              const Divider(height: 24),

              _sectionTitle('General'),
              _row('Category', _fmt(po['category_name'])),
              _row('Supplier', _fmt(po['vendor_name'])),
              _row('From Location', _fmt(po['from_location_name'])),
              _row('Drop Off Location', _fmt(po['drop_off_location_name'])),
              _row('Order Date', _fmt(po['order_date'])),
              _row('Expected Date', _fmt(po['expected_date'])),
              _row('Broker', _fmt(po['broker_name'])),
              _row('Payment Term', _fmt(po['payment_term_type']) +
                  (po['payment_term_days'] != null ? ' (${po['payment_term_days']} days)' : '')),
              if (po['payment_term_note'] != null) _row('Payment Note', _fmt(po['payment_term_note'])),
              _row('GST Terms', po['gst_applicable'] == true ? 'With GST' : 'Without GST'),
              if (po['gst_applicable'] == true) _row('Tax', _fmt(po['tax_name'])),
              if (po['remarks'] != null && po['remarks'].toString().isNotEmpty) _row('Remarks', _fmt(po['remarks'])),

              if ((po['attachments'] as List).isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text('Attachments', style: TextStyle(fontWeight: FontWeight.bold)),
                ...List<String>.from(po['attachments']).map((url) =>
                  InkWell(onTap: () {}, child: Text(url, style: const TextStyle(color: Colors.blue, fontSize: 12)))),
              ],

              const Divider(height: 28),

              if (isWeaving) ..._buildWeavingSection(po) else ..._buildPurchaseSection(po),

              const Divider(height: 28),
              _sectionTitle('Totals'),
              _row('Subtotal', _rs(po['subtotal'])),
              _row('GST', _rs(po['gst_amount'])),
              _row('Broker Commission', _rs(po['broker_commission'])),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text(_rs(po['total_amount']), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo)),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildPurchaseSection(Map<String, dynamic> po) {
    final items = (po['items'] as List?) ?? [];
    return [
      _sectionTitle('Items'),
      if (items.isEmpty) const Text('No items.', style: TextStyle(color: Colors.grey)),
      ...items.map((i) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(i['product_name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text('Qty: ${i['quantity']} ${i['unit'] ?? ''}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                        overflow: TextOverflow.ellipsis),
                  ),
                  Expanded(
                    child: Text('Rate: Rs. ${i['rate']}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis),
                  ),
                  Expanded(
                    child: Text('Amount: Rs. ${i['amount']}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
              if (i['forecast_no'] != null)
                Text('Forecast: ${i['forecast_no']}', style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
              if (_numVal(i['quantity_received']) > 0)
                Text('Received: ${i['quantity_received']}', style: const TextStyle(fontSize: 11, color: Colors.green)),
            ],
          ),
        ),
      )),
    ];
  }

  List<Widget> _buildWeavingSection(Map<String, dynamic> po) {
    return [
      _sectionTitle('Weaving / CPO Details'),
      _row('Warp Yarn', _fmt(po['warp_product_name'])),
      _row('Weft Yarn', _fmt(po['weft_product_name'])),
      _row('Output Greige', _fmt(po['greige_product_name'])),
      _row('Warp Count', _fmt(po['warp_count'])),
      _row('Weft Count', _fmt(po['weft_count'])),
      _row('Reed', _fmt(po['reed'])),
      _row('Pick', _fmt(po['pick'])),
      _row('Width', _fmt(po['width'])),
      _row('Reed Count', _fmt(po['reed_count'])),
      _row('Reed Space', _fmt(po['reed_space'])),
      _row('Total Meters', _fmt(po['total_meters_required'])),
      _row('Rate per Pick', _fmt(po['rate_per_pick'])),
      _row('Sizing (lbs)', _fmt(po['sizing_lbs'])),
      _row('Warping', _fmt(po['warping'])),
      _row('Warp Shrinkage %', _fmt(po['warp_conversion_pct'])),
      _row('Weft Shrinkage %', _fmt(po['weft_conversion_pct'])),
      _row('Warp Yarn Cost Price', _fmt(po['warp_yarn_cost_price'])),
      _row('Weft Yarn Cost Price', _fmt(po['weft_yarn_cost_price'])),

      const Divider(height: 28),
      _sectionTitle('Calculated Preview'),
      _row('Item Name', _fmt(po['item_name'])),
      _row('Warp GSM', _fmt(po['warp_gsm'])),
      _row('Weft GSM', _fmt(po['weft_gsm'])),
      _row('Total GSM', _fmt(po['gsm'])),
      _row('Per Meter Kg', _fmt(po['gsm_kg'])),
      _row('Warp Consumption (lbs/m)', _fmt(po['warp_consumption'])),
      _row('Weft Consumption (lbs/m)', _fmt(po['weft_consumption'])),
      _row('Total Yarn Consumption (lbs)', _fmt(po['total_yarn_weight_consumed'])),
      _row('Warp Yarn Cost (pr/mtr)', _rs(po['warp_yarn_rate'])),
      _row('Weft Yarn Cost (pr/mtr)', _rs(po['weft_yarn_rate'])),
      _row('Total Yarn Cost per Meter', _rs(po['total_yarn_cost_per_meter'])),
      _row('Weaving Rate per Meter', _rs(po['weaving_cost_per_meter'])),
      _row('Sizing Rate per Meter', _rs(po['sizing_rate_per_meter'])),
      _row('Total Weaving Per Meter', _rs(po['weaving_per_meter'])),
      _row('Fabric Cost (per meter)', _rs(po['fabric_cost'])),
      _row('Weaving Amount', _rs(po['weaving_cost'])),
    ];
  }

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.indigo)),
  );

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 150, child: Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13))),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
      ],
    ),
  );
}