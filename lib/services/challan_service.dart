import '../models/models.dart';
import 'api_client.dart';

class ChallanService {
  static Future<List<VendorOption>> vendorsForType(String type) async {
    final data = await ApiClient.get('/challans/vendors-for-type', query: {'type': type});
    return (data as List).map((e) => VendorOption.fromJson(e)).toList();
  }

  static Future<List<PoOption>> posForVendor(String type, int vendorId) async {
    final data = await ApiClient.get('/challans/pos-for-vendor',
        query: {'type': type, 'vendor_id': vendorId.toString()});
    return (data as List).map((e) => PoOption.fromJson(e)).toList();
  }

  static Future<List<ChallanLineItem>> expectedItems(int poId) async {
    final data = await ApiClient.get('/challans/po-expected-items/$poId');
    return (data as List).map((e) => ChallanLineItem.fromJson(e)).toList();
  }

  static Future<List<ChallanSummary>> list({String? status}) async {
    final data = await ApiClient.get('/challans', query: status != null ? {'status': status} : null);
    return (data as List).map((e) => ChallanSummary.fromJson(e)).toList();
  }

  static Future<Map<String, dynamic>> detail(int id) async {
    return await ApiClient.get('/challans/$id') as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> create({
    required int purchaseOrderId,
    required String receivedDate,
    String? vendorChallanNo,
    required bool hasObjection,
    String? objectionRemarks,
    String? remarks,
    required List<ChallanLineItem> items,
    required List<String> imagePaths,
  }) async {
    final fields = <String, String>{
      'purchase_order_id': purchaseOrderId.toString(),
      'received_date': receivedDate,
      'has_objection': hasObjection ? '1' : '0',
      if (vendorChallanNo != null) 'vendor_challan_no': vendorChallanNo,
      if (objectionRemarks != null) 'objection_remarks': objectionRemarks,
      if (remarks != null) 'remarks': remarks,
    };

    for (int i = 0; i < items.length; i++) {
      fields.addAll(items[i].toJson(i));
    }

    final data = await ApiClient.multipart(
      '/challans',
      fields,
      {'challan_images[]': imagePaths},
    );
    return data as Map<String, dynamic>;
  }
}