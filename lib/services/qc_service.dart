import 'api_client.dart';

/// QC of processed fabric: kanta weights, grading, defects.
class QcService {
  static Future<Map<String, dynamic>> list() async => await ApiClient.get('/qc') as Map<String, dynamic>;

  static Future<Map<String, dynamic>> start(int receivingId) async =>
      await ApiClient.post('/qc/start/$receivingId', {}) as Map<String, dynamic>;

  static Future<Map<String, dynamic>> detail(int id) async => await ApiClient.get('/qc/$id') as Map<String, dynamic>;

  static Future<Map<String, dynamic>> save(int id, Map<String, dynamic> body) async =>
      await ApiClient.post('/qc/$id', body) as Map<String, dynamic>;
}
