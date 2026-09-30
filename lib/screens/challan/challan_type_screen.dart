import 'package:flutter/material.dart';
import 'challan_vendor_po_screen.dart';
import 'challan_direct_screen.dart';

class ChallanTypeScreen extends StatelessWidget {
  const ChallanTypeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final types = [
      {'icon': Icons.shopping_cart, 'label': 'Purchasing', 'type': 'purchase'},
      {'icon': Icons.texture, 'label': 'Weaving', 'type': 'weaving'},
      {'icon': Icons.factory, 'label': 'Processing', 'type': 'processing'},
      {'icon': Icons.inventory, 'label': 'Other (No PO)', 'type': 'direct'},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('What are you receiving?')),
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        children: types.map((t) {
          return InkWell(
            onTap: () {
              if (t['type'] == 'direct') {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChallanDirectScreen()));
              } else {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ChallanVendorPoScreen(type: t['type'] as String)));
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.indigo.shade100)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(t['icon'] as IconData, size: 40, color: Colors.indigo),
                  const SizedBox(height: 10),
                  Text(t['label'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}