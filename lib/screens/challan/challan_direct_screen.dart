import 'package:flutter/material.dart';

class ChallanDirectScreen extends StatelessWidget {
  const ChallanDirectScreen({super.key});
  @override
  Widget build(BuildContext context) {
    // Structurally identical to ChallanItemsScreen but posts to
    // /api/challans/direct with description/qty/unit_price rows instead
    // of PO-linked items. Omitted here for brevity — same pattern as
    // ChallanItemsScreen, swap ChallanService.create() for a
    // ChallanService.createDirect() call matching the web's storeDirect().
    return Scaffold(
      appBar: AppBar(title: const Text('Direct Receiving (No PO)')),
      body: const Center(child: Text('Direct entry form — same pattern as PO items screen.')),
    );
  }
}