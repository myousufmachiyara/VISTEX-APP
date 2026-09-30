import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/challan_service.dart';
import 'challan_items_screen.dart';

class ChallanVendorPoScreen extends StatefulWidget {
  final String type;
  const ChallanVendorPoScreen({super.key, required this.type});
  @override
  State<ChallanVendorPoScreen> createState() => _ChallanVendorPoScreenState();
}

class _ChallanVendorPoScreenState extends State<ChallanVendorPoScreen> {
  List<VendorOption> _vendors = [];
  List<PoOption> _pos = [];
  VendorOption? _selectedVendor;
  PoOption? _selectedPo;
  bool _loadingVendors = true;
  bool _loadingPos = false;

  @override
  void initState() {
    super.initState();
    _loadVendors();
  }

  Future<void> _loadVendors() async {
    final vendors = await ChallanService.vendorsForType(widget.type);
    setState(() { _vendors = vendors; _loadingVendors = false; });
  }

  Future<void> _loadPos(VendorOption v) async {
    setState(() { _selectedVendor = v; _selectedPo = null; _loadingPos = true; _pos = []; });
    final pos = await ChallanService.posForVendor(widget.type, v.id);
    setState(() { _pos = pos; _loadingPos = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Vendor & PO')),
      body: _loadingVendors
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Vendor', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<VendorOption>(
                    value: _selectedVendor,
                    hint: const Text('Select Vendor'),
                    items: _vendors.map((v) => DropdownMenuItem(value: v, child: Text(v.name))).toList(),
                    onChanged: (v) { if (v != null) _loadPos(v); },
                  ),
                  const SizedBox(height: 20),
                  const Text('Purchase Order', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  if (_loadingPos) const Center(child: CircularProgressIndicator())
                  else if (_selectedVendor == null) const Text('Select a vendor first', style: TextStyle(color: Colors.grey))
                  else Column(
                    children: _pos.map((po) => Card(
                      color: po.selectable ? Colors.white : Colors.grey.shade100,
                      child: RadioListTile<PoOption>(
                        value: po,
                        groupValue: _selectedPo,
                        onChanged: po.selectable ? (v) => setState(() => _selectedPo = v) : null,
                        title: Text(po.orderNo, style: TextStyle(color: po.selectable ? Colors.black : Colors.grey)),
                        subtitle: Text(po.selectable ? po.status : '${po.status} — view only'),
                      ),
                    )).toList(),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _selectedPo == null ? null : () {
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => ChallanItemsScreen(po: _selectedPo!, vendor: _selectedVendor!),
                      ));
                    },
                    child: const Text('Continue'),
                  ),
                ],
              ),
            ),
    );
  }
}