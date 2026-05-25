import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'models.dart'; // CsvPreview, ImportResult, etc.

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, [this.statusCode]);
  @override
  String toString() => message;
}

class Api {
  static const _base = 'http://127.0.0.1:8000/api';

  static Future<dynamic> _get(String path) async {
    final res = await http.get(Uri.parse('$_base$path'));
    if (res.statusCode >= 400) {
      final body = jsonDecode(res.body);
      throw ApiException(body['detail']?.toString() ?? 'Request failed', res.statusCode);
    }
    return jsonDecode(res.body);
  }

  static Future<dynamic> _post(String path, [Map<String, dynamic>? body]) async {
    final res = await http.post(
      Uri.parse('$_base$path'),
      headers: {'Content-Type': 'application/json'},
      body: body != null ? jsonEncode(body) : '{}',
    );
    if (res.statusCode >= 400) {
      final b = jsonDecode(res.body);
      throw ApiException(b['detail']?.toString() ?? 'Request failed', res.statusCode);
    }
    return jsonDecode(res.body);
  }

  static Future<dynamic> _put(String path, Map<String, dynamic> body) async {
    final res = await http.put(
      Uri.parse('$_base$path'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    if (res.statusCode >= 400) {
      final b = jsonDecode(res.body);
      throw ApiException(b['detail']?.toString() ?? 'Request failed', res.statusCode);
    }
    return jsonDecode(res.body);
  }

  static Future<dynamic> _patch(String path, [Map<String, dynamic>? body]) async {
    final res = await http.patch(
      Uri.parse('$_base$path'),
      headers: {'Content-Type': 'application/json'},
      body: body != null ? jsonEncode(body) : '{}',
    );
    if (res.statusCode >= 400) {
      final b = jsonDecode(res.body);
      throw ApiException(b['detail']?.toString() ?? 'Request failed', res.statusCode);
    }
    return jsonDecode(res.body);
  }

  static Future<dynamic> _delete(String path) async {
    final res = await http.delete(Uri.parse('$_base$path'));
    if (res.statusCode >= 400) {
      final b = jsonDecode(res.body);
      throw ApiException(b['detail']?.toString() ?? 'Request failed', res.statusCode);
    }
    return jsonDecode(res.body);
  }

  // ── Allergens ─────────── (see getCategories/getAllergens below)

  // ── Machines ────────────────────────────────────────────────────────────────
  // ── Orders ──────────────────────────────────────────────────────────────────
  static Future<List<Order>> getOrders({String? status}) async {
    final params = status != null ? '?status=$status' : '';
    final data = await _get('/orders$params') as List;
    return data.map((j) => Order.fromJson(j as Map<String, dynamic>)).toList();
  }

  static Future<List<OrderLine>> getOrderLines({String? status}) async {
    final s = status ?? 'open';
    final data = await _get('/order-lines?status=$s') as List;
    return data.map((j) => OrderLine.fromJson(j as Map<String, dynamic>)).toList();
  }

  static Future<List<OrderLine>> getOrderLinesByOrder(int orderId) async {
    final data = await _get('/orders/$orderId/lines') as List;
    return data.map((j) => OrderLine.fromJson(j as Map<String, dynamic>)).toList();
  }

  // ── Machines ─────────────────────────────────────────────────────────────────
  static Future<List<Machine>> getMachines({bool activeOnly = true}) async {
    final data = await _get('/machines?active_only=$activeOnly') as List;
    return data.map((j) => Machine.fromJson(j)).toList();
  }

  static Future<void> createMachine({
    required String name,
    String shiftStart = '07:20',
    String shiftEnd = '22:00',
    String notes = '',
  }) async {
    await _post('/machines', {
      'name': name,
      'default_shift_start': shiftStart,
      'default_shift_end': shiftEnd,
      'notes': notes,
    });
  }

  static Future<void> updateMachine(int id, Map<String, dynamic> data) async {
    // If only setting active=false, use the deactivate endpoint
    if (data.length == 1 && data.containsKey('active') && data['active'] == false) {
      await _patch('/machines/$id/deactivate');
      return;
    }
    await _put('/machines/$id', data);
  }

  static Future<void> deleteMachine(int id) async {
    await _delete('/machines/$id');
  }

  // ── Shift overrides ─────────────────────────────────────────────────────────
  static Future<List<ShiftOverride>> getOverrides({
    String? fromDate, String? toDate,
  }) async {
    final params = <String>[];
    if (fromDate != null) params.add('from_date=$fromDate');
    if (toDate != null)   params.add('to_date=$toDate');
    final q = params.isNotEmpty ? '?${params.join('&')}' : '';
    final data = await _get('/overrides$q') as List;
    return data.map((j) => ShiftOverride.fromJson(j)).toList();
  }

  static Future<void> createOverride({
    required int machineId,
    required String overrideDate,
    String? shiftStart,
    String? shiftEnd,
    bool closed = false,
    String reason = '',
  }) async {
    await _post('/machines/$machineId/overrides', {
      'override_date': overrideDate,
      'shift_start':   shiftStart,
      'shift_end':     shiftEnd,
      'closed':        closed,
      'reason':        reason,
    });
  }

  static Future<void> deleteOverride(int machineId, String date) async {
    await _delete('/machines/$machineId/overrides/$date');
  }

  // ── Holidays ────────────────────────────────────────────────────────────────
  static Future<List<Holiday>> getHolidays({
    String? fromDate, String? toDate,
  }) async {
    final params = <String>[];
    if (fromDate != null) params.add('from_date=$fromDate');
    if (toDate != null)   params.add('to_date=$toDate');
    final q = params.isNotEmpty ? '?${params.join('&')}' : '';
    final data = await _get('/holidays$q') as List;
    return data.map((j) => Holiday.fromJson(j)).toList();
  }

  static Future<void> createHoliday({
    required String date,
    required String name,
    String type = 'public',
    String notes = '',
  }) async {
    await _post('/holidays', {
      'holiday_date': date,
      'name':         name,
      'holiday_type': type,
      'notes':        notes,
    });
  }

  static Future<void> deleteHoliday(String date) async {
    await _delete('/holidays/$date');
  }

  // ── Calendar ────────────────────────────────────────────────────────────────
  static Future<List<dynamic>> getWorkingDays(
      String startDate, String endDate) async {
    final data = await _get(
        '/calendar/working-days?start_date=$startDate&end_date=$endDate');
    return data as List;
  }

  // ── Products ────────────────────────────────────────────────────────────────
  static Future<List<dynamic>> getCategories() async {
    final data = await _get('/categories') as List;
    return data;
  }

  static Future<List<dynamic>> getAllergens() async {
    final data = await _get('/allergens') as List;
    return data;
  }

  static Future<List<Product>> getProducts({
    bool activeOnly = true,
    String? allergenCode,
    int? categoryId,
    String? deadlineFrom,
    String? deadlineTo,
    String? plannedStatus,
  }) async {
    final params = ['active_only=$activeOnly'];
    if (allergenCode != null)  params.add('allergen_code=$allergenCode');
    if (categoryId != null)    params.add('category_id=$categoryId');
    if (deadlineFrom != null)  params.add('deadline_from=$deadlineFrom');
    if (deadlineTo != null)    params.add('deadline_to=$deadlineTo');
    if (plannedStatus != null) params.add('planned_status=$plannedStatus');
    final data = await _get('/products?${params.join("&")}') as List;
    return data.map((j) => Product.fromJson(j)).toList();
  }

  static Future<Product> getProduct(int id) async {
    final data = await _get('/products/$id');
    return Product.fromJson(data);
  }

  static Future<int> createProduct(Map<String, dynamic> body) async {
    final data = await _post('/products', body);
    return data['id'];
  }

  static Future<void> updateProduct(int id, Map<String, dynamic> body) async {
    await _put('/products/$id', body);
  }

  static Future<void> deleteProduct(int id) async {
    await _delete('/products/$id');
  }

  static Future<CsvPreview> importCsvPreview(
      Uint8List bytes, String filename) async {
    final req = http.MultipartRequest(
        'POST', Uri.parse('$_base/products/import/preview'));
    req.files.add(http.MultipartFile.fromBytes('file', bytes,
        filename: filename));
    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode >= 400) {
      final b = jsonDecode(res.body);
      throw ApiException(b['detail']?.toString() ?? 'Import failed');
    }
    return CsvPreview.fromJson(jsonDecode(res.body));
  }

  static Future<ImportResult> importCsvCommit(
      Uint8List bytes, String filename) async {
    final req = http.MultipartRequest(
        'POST', Uri.parse('$_base/products/import/commit?skip_invalid=true'));
    req.files.add(http.MultipartFile.fromBytes('file', bytes,
        filename: filename));
    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode >= 400) {
      final b = jsonDecode(res.body);
      throw ApiException(b['detail']?.toString() ?? 'Import failed');
    }
    return ImportResult.fromJson(jsonDecode(res.body));
  }

  // ── Schedule view ──────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getConsolidatedSchedule(
      String startDate, String endDate) async {
    final data = await _get('/plans/schedule?start_date=$startDate&end_date=$endDate&include_solved=true');
    return data as Map<String, dynamic>;
  }

  // ── Plans ───────────────────────────────────────────────────────────────────
  static Future<List<Plan>> getPlans({String? status}) async {
    final q = status != null ? '?status=$status' : '';
    final data = await _get('/plans$q') as List;
    return data.map((j) => Plan.fromJson(j)).toList();
  }

  static Future<Map<String, dynamic>> createPlan({
    required String name,
    required String startDate,
    required String endDate,
    String allergenOrder = 'A,B,C,D,E,F',
    String notes = '',
    int timeLimitSeconds = 60,
  }) async {
    return await _post('/plans', {
      'name':               name,
      'start_date':         startDate,
      'end_date':           endDate,
      'allergen_order':     allergenOrder,
      'notes':              notes,
      'time_limit_seconds': timeLimitSeconds,
    });
  }

  static Future<PlanAssignmentsResponse> getPlanAssignments(int planId) async {
    final data = await _get('/plans/$planId/assignments');
    return PlanAssignmentsResponse.fromJson(data);
  }

  static Future<Map<String, dynamic>> replan(int planId) async {
    return await _post('/plans/$planId/replan', {});
  }

  // ── Granular locking ──────────────────────────────────────────────────────

  /// Lock a single step (one bar in Gantt) by its assignment id
  static Future<Map<String, dynamic>> lockStep(
      int planId, int assignmentId, String reason) async {
    return await _patch('/plans/$planId/lock/step',
        {'assignment_id': assignmentId, 'reason': reason});
  }

  static Future<Map<String, dynamic>> unlockStep(
      int planId, int assignmentId) async {
    return await _patch('/plans/$planId/unlock/step',
        {'assignment_id': assignmentId, 'reason': ''});
  }

  /// Soft lock — product stays on same day, solver picks best time and machine
  static Future<Map<String, dynamic>> softLockProduct(
      int planId, int productId, String reason) async {
    return await _patch('/plans/$planId/soft-lock/product/$productId',
        {'reason': reason});
  }

  static Future<Map<String, dynamic>> softUnlockProduct(
      int planId, int productId) async {
    return await _patch('/plans/$planId/soft-unlock/product/$productId', {});
  }

  /// Lock all steps of a product
  static Future<Map<String, dynamic>> lockProduct(
      int planId, int productId, String reason) async {
    return await _patch('/plans/$planId/lock/product/$productId',
        {'reason': reason});
  }

  static Future<Map<String, dynamic>> unlockProduct(
      int planId, int productId) async {
    return await _patch('/plans/$planId/unlock/product/$productId', {});
  }

  /// Lock all assignments in a date range
  static Future<Map<String, dynamic>> lockDateRange(
      int planId, String dateFrom, String dateTo,
      {bool locked = true, String reason = ''}) async {
    return await _patch('/plans/$planId/lock/dates', {
      'date_from': dateFrom,
      'date_to':   dateTo,
      'locked':    locked,
      'reason':    reason,
    });
  }

  // ── Legacy lock methods (kept for compatibility) ──────────────────────────
  static Future<void> lockAssignment(
      int planId, int productId, String reason) async {
    await _patch('/plans/$planId/assignments/$productId/lock',
        {'reason': reason});
  }

  static Future<void> unlockAssignment(int planId, int productId) async {
    await _patch('/plans/$planId/assignments/$productId/unlock');
  }

  static Future<void> publishPlan(int planId) async {
    await _patch('/plans/$planId/publish');
  }

  static Future<void> archivePlan(int planId) async {
    await _patch('/plans/$planId/archive');
  }
}