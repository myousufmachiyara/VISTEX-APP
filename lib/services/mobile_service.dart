import 'api_client.dart';

/// The app's window on every web module (/api/m/...). The server describes lists, record pages and forms;
/// the screens in lib/screens/m render whatever it sends.
class MobileService {
  static Future<Map<String, dynamic>> menu() async =>
      Map<String, dynamic>.from(await ApiClient.get('/m/menu') as Map);

  static Future<Map<String, dynamic>> list(String module, {int page = 1, String? q, Map<String, String>? filters}) async {
    final query = <String, String>{'page': '$page'};
    if (q != null && q.isNotEmpty) query['q'] = q;
    if (filters != null) {
      filters.forEach((k, v) {
        if (v.isNotEmpty) query[k] = v;
      });
    }
    return Map<String, dynamic>.from(await ApiClient.get('/m/$module', query: query) as Map);
  }

  static Future<Map<String, dynamic>> record(String module, int id) async =>
      Map<String, dynamic>.from(await ApiClient.get('/m/$module/$id') as Map);

  static Future<Map<String, dynamic>> form(String module, String form, Map<String, String> ctx) async =>
      Map<String, dynamic>.from(await ApiClient.get('/m/$module/forms/$form', query: ctx.isEmpty ? null : ctx) as Map);

  static Future<Map<String, dynamic>> submit(String module, String form, Map<String, String> ctx,
      Map<String, dynamic> values, Map<String, List<String>> files) async {
    final query = ctx.isEmpty ? null : ctx;
    final res = files.isEmpty
        ? await ApiClient.postQuery('/m/$module/forms/$form', values, query: query)
        : await ApiClient.multipartNested('/m/$module/forms/$form', values, files, query: query);
    return Map<String, dynamic>.from(res as Map);
  }

  /// Server-side calculation of a form's current values (no save).
  static Future<Map<String, dynamic>> preview(String module, String form, Map<String, String> ctx, Map<String, dynamic> values) async =>
      Map<String, dynamic>.from(await ApiClient.postQuery('/m/$module/forms/$form/preview', values, query: ctx.isEmpty ? null : ctx) as Map);

  static Future<Map<String, dynamic>> runAction(String module, int id, int index, [Map<String, dynamic>? input]) async =>
      Map<String, dynamic>.from(await ApiClient.post('/m/$module/$id/actions/$index', input ?? {}) as Map);

  /// The web's own lookup endpoints (vendor locations, stock lots ...), as raw JSON.
  static Future<dynamic> options(String route, Map<String, String> params) =>
      ApiClient.get('/m/options/$route', query: params.isEmpty ? null : params);

  /// A short-lived link that opens a print / export in the phone's browser.
  static Future<String> fileLink(String route, Map<String, String> params) async {
    final res = await ApiClient.get('/m/file-link', query: {'route': route, ...params}) as Map;
    return res['url'].toString();
  }

  static Future<Map<String, dynamic>> reports() async =>
      Map<String, dynamic>.from(await ApiClient.get('/m/reports') as Map);

  static Future<Map<String, dynamic>> report(String group, String key, Map<String, String> filters) async =>
      Map<String, dynamic>.from(await ApiClient.get('/m/reports/$group/$key', query: filters.isEmpty ? null : filters) as Map);
}
