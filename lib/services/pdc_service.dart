import '../models/models.dart';
import 'api_client.dart';

class PdcService {
  static Future<List<PdcSummary>> list() async {
    final data = await ApiClient.get('/pdcs');
    return (data as List).map((e) => PdcSummary.fromJson(e)).toList();
  }

  static Future<Map<String, dynamic>> detail(int id) async {
    return await ApiClient.get('/pdcs/$id') as Map<String, dynamic>;
  }
}