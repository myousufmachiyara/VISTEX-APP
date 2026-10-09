import '../models/models.dart';
import 'api_client.dart';

class ChallanService {
  static Future<List<CategoryOption>> categories() async {
    final data = await ApiClient.get('/challans/categories');
    return (data as List).map((e) => CategoryOption.fromJson(e)).toList();
  }

  static Future<List<VendorPoGroup>> categoryPos(int categoryId) async {
    final data = await ApiClient.get('/challans/category-pos', query: {'category_id': categoryId.toString()});
    return (data as List).map((e) => VendorPoGroup.fromJson(e)).toList();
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
    String? voicePath,
    String? remarks,
    TransportDetails? transport,
    required List<ChallanLineItem> items,
    required List<String> imagePaths,
  }) async {
    final fields = <String, String>{
      ...?transport?.toFields(),
      'purchase_order_id': purchaseOrderId.toString(),
      'received_date': receivedDate,
      'has_objection': hasObjection ? '1' : '0',
      if (vendorChallanNo != null) 'vendor_challan_no': vendorChallanNo,
      if (objectionRemarks != null && objectionRemarks.isNotEmpty) 'objection_remarks': objectionRemarks,
      if (remarks != null) 'remarks': remarks,
    };
    for (int i = 0; i < items.length; i++) {
      fields.addAll(items[i].toJson(i));
    }
    final data = await ApiClient.multipart('/challans', fields, {
      'challan_images[]': imagePaths,
      if (voicePath != null) 'objection_voice': [voicePath],
    });
    return data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> createDirect({
    required int categoryId,
    required String vendorName,
    required String receivedDate,
    String? remarks,
    TransportDetails? transport,
    required List<DirectItem> items,
    required List<String> imagePaths,
  }) async {
    final fields = <String, String>{
      ...?transport?.toFields(),
      'category_id': categoryId.toString(),
      'vendor_name': vendorName,
      'received_date': receivedDate,
      if (remarks != null && remarks.isNotEmpty) 'remarks': remarks,
    };
    for (int i = 0; i < items.length; i++) {
      fields.addAll(items[i].toFields(i));
    }
    final data = await ApiClient.multipart('/challans/direct', fields, {'challan_images[]': imagePaths});
    return data as Map<String, dynamic>;
  }

  /// Edit a challan before the incharge inspects it.
  /// [fields] holds the text fields (see API docs); [keepImages] are the server paths
  /// from `image_paths` that stay; [newImagePaths] are new local photos.
  static Future<Map<String, dynamic>> update({
    required int id,
    required Map<String, String> fields,
    required List<String> keepImages,
    List<String> newImagePaths = const [],
    String? newVoicePath,
  }) async {
    final all = <String, String>{...fields};
    for (int i = 0; i < keepImages.length; i++) {
      all['keep_images[$i]'] = keepImages[i];
    }
    final data = await ApiClient.multipart('/challans/$id/update', all, {
      if (newImagePaths.isNotEmpty) 'challan_images[]': newImagePaths,
      if (newVoicePath != null) 'objection_voice': [newVoicePath],
    });
    return data as Map<String, dynamic>;
  }
}
