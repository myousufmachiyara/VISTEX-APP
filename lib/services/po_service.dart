import '../models/models.dart';
import 'api_client.dart';

class PoService {
  static Future<List<PoSummary>> list({String? status, String? type}) async {
    final query = <String, String>{};
    if (status != null) query['status'] = status;
    if (type != null) query['type'] = type;
    final data = await ApiClient.get('/purchase-orders', query: query.isEmpty ? null : query);
    return (data as List).map((e) => PoSummary.fromJson(e)).toList();
  }

  static Future<Map<String, dynamic>> detail(int id) async {
    return await ApiClient.get('/purchase-orders/$id') as Map<String, dynamic>;
  }
}