import '../models/models.dart';
import 'api_client.dart';

/// Challan OUT: gate passes approved to leave, and the gate's check-out.
class GatePassService {
  static Future<Map<String, dynamic>> list() async =>
      await ApiClient.get('/gate-passes') as Map<String, dynamic>;

  static Future<Map<String, dynamic>> detail(int id) async =>
      await ApiClient.get('/gate-passes/$id') as Map<String, dynamic>;

  static Future<Map<String, dynamic>> dispatch({
    required int id,
    required TransportDetails transport,
    String? remarks,
    List<String> imagePaths = const [],
  }) async {
    final fields = <String, String>{
      ...transport.toFields(),
      if (remarks != null && remarks.trim().isNotEmpty) 'gate_remarks': remarks.trim(),
    };
    final data = await ApiClient.multipart('/gate-passes/$id/dispatch', fields, {
      if (imagePaths.isNotEmpty) 'gate_images[]': imagePaths,
    });
    return data as Map<String, dynamic>;
  }
}
