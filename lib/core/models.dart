import 'package:flutter/material.dart';
// models.dart — data classes for ScheduleAI Flutter app

// SQL Server BIT columns return 0/1 integers, not Dart bools
bool _toBool(dynamic v) {
  if (v == null) return false;
  if (v is bool) return v;
  if (v is int) return v != 0;
  return false;
}

class Machine {
  final int id;
  final String name;
  final String defaultShiftStart;
  final String defaultShiftEnd;
  final bool active;
  final String? notes;

  const Machine({
    required this.id,
    required this.name,
    required this.defaultShiftStart,
    required this.defaultShiftEnd,
    required this.active,
    this.notes,
  });

  factory Machine.fromJson(Map<String, dynamic> j) => Machine(
        id: j['id'] as int,
        name: j['name'].toString(),
        defaultShiftStart: (j['default_shift_start'] ?? '07:20') as String,
        defaultShiftEnd: (j['default_shift_end'] ?? '22:00') as String,
        active: _toBool(j['active']),
        notes: j['notes']?.toString(),
      );
}

class AllergenConfig {
  final String code;
  final String name;
  final int sortOrder;
  final String colourHex;
  final bool active;

  const AllergenConfig({
    required this.code,
    required this.name,
    required this.sortOrder,
    required this.colourHex,
    required this.active,
  });

  factory AllergenConfig.fromJson(Map<String, dynamic> j) => AllergenConfig(
        code: j['allergen_code'],
        name: j['allergen_name'],
        sortOrder: j['sort_order'],
        colourHex: j['colour_hex'],
        active: j['active'] ?? true,
      );
}

class MachineOption {
  final String machineName;
  final int durationMin;

  const MachineOption({required this.machineName, required this.durationMin});

  factory MachineOption.fromJson(Map<String, dynamic> j) => MachineOption(
        machineName: (j['machine_name'] ?? j['machine_id'] ?? '').toString(),
        durationMin: (j['duration_min'] ?? 30) as int,
      );

  Map<String, dynamic> toJson() => {
        'machine_name': machineName,
        'duration_min': durationMin,
      };
}

class Product {
  final int id;
  final String name;
  final int categoryId;
  final String categoryName;
  final int? allergenId;
  final String? allergenCode;
  final String? allergenName;
  final String? allergenColour;
  final int priority;
  final String? notes;
  final bool active;
  final String? position;   // 'first', 'last', or null
  final String? createdAt;
  final String? updatedAt;

  const Product({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    this.allergenId,
    this.allergenCode,
    this.allergenName,
    this.allergenColour,
    required this.priority,
    this.notes,
    required this.active,
    this.position,
    this.createdAt,
    this.updatedAt,
  });

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id:             j['id'] as int,
        name:           j['name'].toString(),
        categoryId:     (j['category_id'] ?? 0) as int,
        categoryName:   (j['category_name'] ?? '').toString(),
        allergenId:     j['allergen_id'] as int?,
        allergenCode:   j['allergen_code']?.toString(),
        allergenName:   j['allergen_name']?.toString(),
        allergenColour: j['allergen_colour']?.toString(),
        priority:       int.tryParse(j['priority'].toString()) ?? 5,
        notes:          j['notes']?.toString(),
        active:         _toBool(j['active']),
        position:       j['position']?.toString(),
        createdAt:      j['created_at']?.toString(),
        updatedAt:      j['updated_at']?.toString(),
      );

  String? get allergen => allergenCode;
  bool get hasAllergen => allergenCode != null && allergenCode!.isNotEmpty;
  bool get isFirst => position == 'first';
  bool get isLast  => position == 'last';
}

class Plan {
  final int id;
  final String name;
  final String startDate;
  final String endDate;
  final String allergenOrder;
  final String status;
  final int? solveTimeMs;
  final int? jobsScheduled;
  final int? jobsTotal;
  final String? notes;
  final String? createdAt;

  const Plan({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.allergenOrder,
    required this.status,
    this.solveTimeMs,
    this.jobsScheduled,
    this.jobsTotal,
    this.notes,
    this.createdAt,
  });

  factory Plan.fromJson(Map<String, dynamic> j) => Plan(
        id: j['id'],
        name: j['name'],
        startDate: j['start_date'],
        endDate: j['end_date'],
        allergenOrder: j['allergen_order'] ?? 'A,B,C,D,E,F',
        status: j['status'] ?? 'draft',
        solveTimeMs: j['solve_time_ms'],
        jobsScheduled: j['jobs_scheduled'],
        jobsTotal: j['jobs_total'],
        notes: j['notes'],
        createdAt: j['created_at'],
      );

  String get progressText => jobsTotal != null && jobsTotal! > 0
      ? '${jobsScheduled ?? 0}/${jobsTotal} jobs'
      : '—';

  double get progressPct => (jobsTotal != null && jobsTotal! > 0)
      ? (jobsScheduled ?? 0) / jobsTotal!
      : 0;
}

class Assignment {
  final int id;
  final int planId;
  final int productId;
  final String productName;
  final int machineId;
  final String machineName;
  final String? machineTypeName;
  final String scheduledDate;
  final String startTime;
  final String endTime;
  final int durationMinutes;
  final String? allergen;
  final String? positionSlot;
  final bool locked;
  final String? lockReason;
  final String? lockScope;      // 'step' | 'product' | 'date' | 'soft' | null
  final String? productPosition; // 'first' | 'last' | null — from M_Product
  final String? orderNumber;     // e.g. 'ORD-001'
  final int version;
  // Multi-step fields
  final int? categoryStepId;
  final int? stepNumber;
  final String? stepName;

  const Assignment({
    required this.id,
    required this.planId,
    required this.productId,
    required this.productName,
    required this.machineId,
    required this.machineName,
    this.machineTypeName,
    required this.scheduledDate,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    this.allergen,
    this.positionSlot,
    required this.locked,
    this.lockReason,
    this.lockScope,
    this.productPosition,
    this.orderNumber,
    required this.version,
    this.categoryStepId,
    this.stepNumber,
    this.stepName,
  });

  factory Assignment.fromJson(Map<String, dynamic> j) => Assignment(
        id:              j['id'] as int,
        planId:          j['plan_id'] as int,
        productId:       j['product_id'] as int,
        productName:     j['product_name'].toString(),
        machineId:       j['machine_id'] as int,
        machineName:     j['machine_name'].toString(),
        machineTypeName: j['machine_type_name']?.toString(),
        scheduledDate:   j['scheduled_date'].toString(),
        startTime:       j['start_time'].toString(),
        endTime:         j['end_time'].toString(),
        durationMinutes: j['duration_minutes'] as int,
        allergen:        j['allergen']?.toString(),
        positionSlot:    j['position_slot']?.toString(),
        locked:          _toBool(j['locked']),
        lockReason:      j['lock_reason']?.toString(),
        lockScope:       j['lock_scope']?.toString(),
        productPosition: j['product_position']?.toString(),
        orderNumber:     j['order_number']?.toString(),
        version:         (j['version'] ?? 1) as int,
        categoryStepId:  j['category_step_id'] as int?,
        stepNumber:      j['step_number'] as int?,
        stepName:        j['step_name']?.toString(),
      );

  bool get hasAllergen    => allergen != null && allergen!.isNotEmpty;
  bool get isMultiStep    => stepNumber != null;
  bool get isFirst        => productPosition == 'first';
  bool get isLast         => productPosition == 'last';

  // Lock border colour by scope
  Color get lockColor {
    switch (lockScope) {
      case 'step':    return const Color(0xFF0369A1); // blue
      case 'product': return const Color(0xFFD97706); // amber
      case 'date':    return const Color(0xFF991B1B); // red
      case 'soft':    return const Color(0xFF7C3AED); // purple — soft lock
      default:        return const Color(0xFF888888);
    }
  }

  String get lockLabel {
    switch (lockScope) {
      case 'step':    return 'Step lock';
      case 'product': return 'Product lock';
      case 'date':    return 'Date lock';
      case 'soft':    return 'Soft lock';
      default:        return 'Locked';
    }
  }
}

// Product with all its steps (from by_product grouping)
class ProductSchedule {
  final int productId;
  final String productName;
  final String? allergen;
  final bool locked;
  final List<Assignment> steps;

  const ProductSchedule({
    required this.productId,
    required this.productName,
    this.allergen,
    required this.locked,
    required this.steps,
  });

  factory ProductSchedule.fromJson(Map<String, dynamic> j) => ProductSchedule(
        productId:   j['product_id'] as int,
        productName: j['product_name'].toString(),
        allergen:    j['allergen']?.toString(),
        locked:      _toBool(j['locked']),
        steps: (j['steps'] as List)
            .map((s) => Assignment.fromJson(s as Map<String, dynamic>))
            .toList(),
      );

  String get dateRange {
    if (steps.isEmpty) return '';
    final dates = steps.map((s) => s.scheduledDate).toSet().toList()..sort();
    return dates.length == 1 ? dates.first : '${dates.first} – ${dates.last}';
  }

  String get timeRange {
    if (steps.isEmpty) return '';
    return '${steps.first.startTime} → ${steps.last.endTime}';
  }
}

class Holiday {
  final int id;
  final String holidayDate;
  final String name;
  final String holidayType;
  final String? notes;

  const Holiday({
    required this.id,
    required this.holidayDate,
    required this.name,
    required this.holidayType,
    this.notes,
  });

  factory Holiday.fromJson(Map<String, dynamic> j) => Holiday(
        id: j['id'],
        holidayDate: j['holiday_date'],
        name: j['name'],
        holidayType: j['holiday_type'],
        notes: j['notes'],
      );
}

class ShiftOverride {
  final int id;
  final int machineId;
  final String machineName;
  final String overrideDate;
  final String? shiftStart;
  final String? shiftEnd;
  final bool closed;
  final String? reason;

  const ShiftOverride({
    required this.id,
    required this.machineId,
    required this.machineName,
    required this.overrideDate,
    this.shiftStart,
    this.shiftEnd,
    required this.closed,
    this.reason,
  });

  factory ShiftOverride.fromJson(Map<String, dynamic> j) => ShiftOverride(
        id: j['id'],
        machineId: j['machine_id'],
        machineName: j['machine_name'],
        overrideDate: j['override_date'],
        shiftStart: j['shift_start'],
        shiftEnd: j['shift_end'],
        closed: j['closed'] ?? false,
        reason: j['reason'],
      );
}

// ── API response wrappers ─────────────────────────────────────────────────────

class PlanAssignmentsResponse {
  final int planId;
  final List<Assignment> assignments;
  final Map<String, Map<String, List<Assignment>>> byMachine;
  final List<ProductSchedule> byProduct;
  final int lockedCount;
  final List<Map<String, dynamic>> unscheduled;

  const PlanAssignmentsResponse({
    required this.planId,
    required this.assignments,
    required this.byMachine,
    required this.byProduct,
    required this.lockedCount,
    required this.unscheduled,
  });

  factory PlanAssignmentsResponse.fromJson(Map<String, dynamic> j) {
    final assignments = (j['assignments'] as List)
        .map((a) => Assignment.fromJson(a as Map<String, dynamic>))
        .toList();

    final byMachine = <String, Map<String, List<Assignment>>>{};
    final raw = j['by_machine'] as Map<String, dynamic>? ?? {};
    raw.forEach((machine, dates) {
      byMachine[machine] = {};
      (dates as Map<String, dynamic>).forEach((date, jobs) {
        byMachine[machine]![date] = (jobs as List)
            .map((a) => Assignment.fromJson(a as Map<String, dynamic>))
            .toList();
      });
    });

    final byProduct = (j['by_product'] as List? ?? [])
        .map((p) => ProductSchedule.fromJson(p as Map<String, dynamic>))
        .toList();

    return PlanAssignmentsResponse(
      planId:      j['plan_id'] as int,
      assignments: assignments,
      byMachine:   byMachine,
      byProduct:   byProduct,
      lockedCount: j['locked_count'] ?? 0,
      unscheduled: List<Map<String, dynamic>>.from(j['unscheduled'] ?? []),
    );
  }

  List<String> get machines => byMachine.keys.toList()..sort();
}

class ImportResult {
  final int inserted;
  final int updated;
  final List<Map<String, dynamic>> errors;

  const ImportResult({
    required this.inserted,
    required this.updated,
    required this.errors,
  });

  factory ImportResult.fromJson(Map<String, dynamic> j) => ImportResult(
        inserted: (j['inserted'] ?? 0) as int,
        updated:  (j['updated']  ?? 0) as int,
        errors: List<Map<String, dynamic>>.from(j['errors'] ?? []),
      );
}

class CsvPreview {
  final int totalRows;
  final int validRows;
  final int invalidRows;
  final List<Map<String, dynamic>> rows;

  const CsvPreview({
    required this.totalRows,
    required this.validRows,
    required this.invalidRows,
    required this.rows,
  });

  factory CsvPreview.fromJson(Map<String, dynamic> j) => CsvPreview(
        totalRows:   (j['total_rows']   ?? 0) as int,
        validRows:   (j['valid_rows']   ?? 0) as int,
        invalidRows: (j['invalid_rows'] ?? 0) as int,
        rows: List<Map<String, dynamic>>.from(j['rows'] ?? []),
      );

  List<Map<String, dynamic>> get errorRows =>
      rows.where((r) => r['valid'] == false).toList();
}

// ── Order ─────────────────────────────────────────────────────────────────────
class Order {
  final int    id;
  final String orderNumber;
  final String customerName;
  final String orderDate;
  final String requiredDate;
  final String status;
  final String notes;
  final int    lineCount;

  const Order({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.orderDate,
    required this.requiredDate,
    required this.status,
    required this.notes,
    required this.lineCount,
  });

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id:           j['id'] as int,
        orderNumber:  j['order_number'].toString(),
        customerName: j['customer_name']?.toString() ?? '',
        orderDate:    j['order_date']?.toString() ?? '',
        requiredDate: j['required_date']?.toString() ?? '',
        status:       j['status']?.toString() ?? 'open',
        notes:        j['notes']?.toString() ?? '',
        lineCount:    (j['line_count'] ?? 0) as int,
      );

  bool get isOpen      => status == 'open';
  bool get isPlanned   => status == 'planned';
  bool get isCancelled => status == 'cancelled';
}

// ── OrderLine ─────────────────────────────────────────────────────────────────
class OrderLine {
  final int     id;
  final int     orderId;
  final String  orderNumber;
  final String  customerName;
  final int     productId;
  final String  productName;
  final String? allergen;
  final int     quantity;
  final String? deadline;
  final int     priority;
  final String  status;
  final String? notes;

  const OrderLine({
    required this.id,
    required this.orderId,
    required this.orderNumber,
    required this.customerName,
    required this.productId,
    required this.productName,
    this.allergen,
    required this.quantity,
    this.deadline,
    required this.priority,
    required this.status,
    this.notes,
  });

  factory OrderLine.fromJson(Map<String, dynamic> j) => OrderLine(
        id:           j['id'] as int,
        orderId:      j['order_id'] as int,
        orderNumber:  j['order_number']?.toString() ?? '',
        customerName: j['customer_name']?.toString() ?? '',
        productId:    j['product_id'] as int,
        productName:  j['product_name']?.toString() ?? '',
        allergen:     j['allergen']?.toString(),
        quantity:     (j['quantity'] ?? 1) as int,
        deadline:     j['deadline']?.toString(),
        priority:     (j['priority'] ?? 5) as int,
        status:       j['status']?.toString() ?? 'open',
        notes:        j['notes']?.toString(),
      );

  bool get hasAllergen  => allergen != null && allergen!.isNotEmpty;
  bool get isOpen       => status == 'open';
  bool get isOverdue {
    if (deadline == null) return false;
    try {
      return DateTime.parse(deadline!).isBefore(DateTime.now());
    } catch (_) { return false; }
  }

  Color get deadlineColor {
    if (deadline == null) return const Color(0xFF6B7280);
    try {
      final dl   = DateTime.parse(deadline!);
      final now  = DateTime.now();
      final days = dl.difference(now).inDays;
      if (days < 0)  return const Color(0xFFDC2626); // overdue — red
      if (days == 0) return const Color(0xFFD97706); // today — amber
      if (days <= 2) return const Color(0xFFF59E0B); // soon — yellow
      return const Color(0xFF059669);                // ok — green
    } catch (_) { return const Color(0xFF6B7280); }
  }
}