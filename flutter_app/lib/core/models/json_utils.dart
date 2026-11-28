double toD(dynamic v) => v is num ? v.toDouble() : (v is String ? (double.tryParse(v) ?? 0) : 0);
int toI(dynamic v) => v is num ? v.toInt() : 0;
DateTime? toDate(dynamic v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;
Map<String, dynamic> asMap(dynamic v) => v is Map<String, dynamic> ? v : <String, dynamic>{};
List<Map<String, dynamic>> asMapList(dynamic v) =>
    v is List ? v.whereType<Map<String, dynamic>>().toList() : <Map<String, dynamic>>[];
