import '../models/models.dart';
import 'api_client.dart';

/// Category-incharge inspection of gate challans.
class ReviewService {
  static Future<List<PendingReview>> pending() async {
    final data = await ApiClient.get('/challans/pending-review');
    return (data as List).map((e) => PendingReview.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  static Future<ReviewData> load(int challanId) async {
    final data = await ApiClient.get('/challans/$challanId/review');
    return ReviewData.fromJson(Map<String, dynamic>.from(data));
  }

  /// decision: accept | accept_with_objection | amend | reject
  static Future<Map<String, dynamic>> submit({
    required int challanId,
    required String decision,
    required List<ReviewLine> lines,
    String? remarks,
    bool isFinalReceiving = false,
    Map<String, dynamic>? amend,
  }) async {
    final body = <String, dynamic>{
      'decision': decision,
      'lines': lines.map((l) => l.toJson()).toList(),
      if (remarks != null && remarks.trim().isNotEmpty) 'remarks': remarks.trim(),
      if (isFinalReceiving) 'is_final_receiving': true,
      if (amend != null && amend.isNotEmpty) 'amend': amend,
    };
    final data = await ApiClient.post('/challans/$challanId/review', body);
    return Map<String, dynamic>.from(data);
  }
}
