import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/theme.dart';
import '../../widgets.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  // Date range
  late TextEditingController _startCtrl;
  late TextEditingController _endCtrl;

  // Data
  Map<String, dynamic>? _data;
  bool _loading = false;
  String? _error;

  // Filters
  String? _selectedMachine; // null = all machines
  List<String> _allMachines = [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end   = DateTime(now.year, now.month + 1, 0);
    _startCtrl = TextEditingController(
        text: start.toIso8601String().substring(0, 10));
    _endCtrl   = TextEditingController(
        text: end.toIso8601String().substring(0, 10));
    _load();
  }

  @override
  void dispose() {
    _startCtrl.dispose();
    _endCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await Api.getConsolidatedSchedule(
          _startCtrl.text.trim(), _endCtrl.text.trim());
      // Extract all machine names across all days
      final machines = <String>{};
      final byDate = data['by_date'] as Map<String, dynamic>? ?? {};
      for (final day in byDate.values) {
        final byMachine = day['by_machine'] as Map<String, dynamic>? ?? {};
        machines.addAll(byMachine.keys.cast<String>());
      }
      setState(() {
        _data            = data;
        _allMachines     = machines.toList()..sort();
        _selectedMachine = null;
        _loading         = false;
      });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _pickDate(TextEditingController ctrl) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(ctrl.text) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.accent),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      ctrl.text = picked.toIso8601String().substring(0, 10);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        // ── Toolbar ──────────────────────────────────────────────────────
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(children: [
            // Date range pickers
            _DateField(ctrl: _startCtrl, label: 'From',
                onTap: () => _pickDate(_startCtrl)),
            const SizedBox(width: 8),
            const Text('→', style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(width: 8),
            _DateField(ctrl: _endCtrl, label: 'To',
                onTap: () => _pickDate(_endCtrl)),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              icon: const Icon(Icons.search, size: 15),
              label: const Text('Load'),
              onPressed: _loading ? null : _load,
            ),

            const SizedBox(width: 24),
            const SizedBox(height: 32, child: VerticalDivider()),
            const SizedBox(width: 16),

            // Machine filter
            const Text('Machine:', style: TextStyle(
                fontSize: 12, color: AppColors.textMuted)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(4),
                color: AppColors.surface,
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String?>(
                  value: _selectedMachine,
                  hint: const Text('All machines',
                      style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                  items: [
                    const DropdownMenuItem(value: null,
                        child: Text('All machines')),
                    ..._allMachines.map((m) => DropdownMenuItem(
                        value: m, child: Text(m))),
                  ],
                  onChanged: _allMachines.isEmpty
                      ? null
                      : (v) => setState(() => _selectedMachine = v),
                  style: const TextStyle(fontSize: 13, color: AppColors.text),
                ),
              ),
            ),

            const Spacer(),

            // Context note
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.infoBg,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'Approved & solved plans · Approve a plan in Planning to include it here',
                style: TextStyle(fontSize: 11, color: AppColors.info),
              ),
            ),
            const SizedBox(width: 12),

            // Summary chips
            if (_data != null) ...[
              _SummaryChip(
                label: 'Jobs',
                value: '${_data!['total_jobs'] ?? 0}',
                color: AppColors.text,
              ),
              const SizedBox(width: 8),
              _SummaryChip(
                label: 'Days covered',
                value: '${_data!['covered_days'] ?? 0}',
                color: AppColors.ok,
              ),
              const SizedBox(width: 8),
              // Plans used indicator
              if ((_data!['plans_used'] as List?)?.isNotEmpty == true)
                _PlansUsedChip(
                    plans: List<Map<String, dynamic>>.from(
                        _data!['plans_used'] as List)),
            ],
          ]),
        ),
        const Divider(),

        // ── Content ──────────────────────────────────────────────────────
        Expanded(child: _buildBody()),
      ]),
    );
  }

  Widget _buildBody() {
    if (_loading) return const AppLoading(message: 'Loading schedule…');
    if (_error != null) return ErrorBanner(_error!, onRetry: _load);
    if (_data == null) return const EmptyState(message: 'Select a date range and press Load');

    final byDate = _data!['by_date'] as Map<String, dynamic>? ?? {};
    final sortedDates = byDate.keys.toList()..sort();

    if (sortedDates.isEmpty) {
      return const EmptyState(
        icon: Icons.event_busy_outlined,
        message: 'No data in this date range',
        sub: 'Publish a plan that covers these dates',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sortedDates.length,
      itemBuilder: (ctx, i) {
        final dateStr = sortedDates[i];
        final day = byDate[dateStr] as Map<String, dynamic>;
        return _DayCard(
          dateStr: dateStr,
          day: day,
          machineFilter: _selectedMachine,
        );
      },
    );
  }
}

// ── Day card ──────────────────────────────────────────────────────────────────
class _DayCard extends StatelessWidget {
  final String dateStr;
  final Map<String, dynamic> day;
  final String? machineFilter;

  const _DayCard({
    required this.dateStr,
    required this.day,
    required this.machineFilter,
  });

  String _dayName(String ds) {
    try {
      final d = DateTime.parse(ds);
      const days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
      return days[d.weekday - 1];
    } catch (_) { return '?'; }
  }

  @override
  Widget build(BuildContext context) {
    final covered   = day['covered'] as bool? ?? false;
    final planName  = day['plan_name'] as String?;
    final byMachine = day['by_machine'] as Map<String, dynamic>? ?? {};
    final dow       = _dayName(dateStr);
    final isWeekend = dow == 'Sat' || dow == 'Sun';

    final machines = machineFilter != null
        ? (byMachine.containsKey(machineFilter!) ? [machineFilter!] : <String>[])
        : (byMachine.keys.toList()..sort());

    // Skip uncovered days cleanly — just a light separator line
    if (!covered) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          SizedBox(
            width: 52,
            child: Text(dow,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w500,
                  color: isWeekend
                      ? AppColors.border
                      : AppColors.textMuted.withOpacity(0.5),
                )),
          ),
          const SizedBox(width: 12),
          Text(dateStr,
              style: TextStyle(
                fontFamily: 'JetBrainsMono', fontSize: 11,
                color: isWeekend
                    ? AppColors.border
                    : AppColors.textMuted.withOpacity(0.4),
              )),
          const SizedBox(width: 12),
          Expanded(child: Container(
            height: 0.5,
            color: AppColors.border.withOpacity(0.4),
          )),
        ]),
      );
    }

    // Covered day — full card
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── Light date strip ─────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border, width: 0.5)),
          ),
          child: Row(children: [
            // Day pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isWeekend ? AppColors.surface2 : AppColors.accentDim,
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(dow,
                  style: TextStyle(
                    fontSize: 10, fontWeight: FontWeight.w700,
                    color: isWeekend ? AppColors.textMuted : const Color(0xFF7A4F00),
                  )),
            ),
            const SizedBox(width: 10),
            Text(dateStr,
                style: const TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 13, fontWeight: FontWeight.w600,
                  color: AppColors.text,
                )),
            const SizedBox(width: 10),
            Text(
              '${machines.length} machine${machines.length == 1 ? '' : 's'}  ·  '
              '${(day['assignments'] as List?)?.length ?? 0} jobs',
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
            const Spacer(),
            if (planName != null)
              Text(planName,
                  style: const TextStyle(
                    fontSize: 10, color: AppColors.textMuted,
                    fontFamily: 'JetBrainsMono',
                  )),
          ]),
        ),

        // ── Machine rows ─────────────────────────────────────────────────
        if (machines.isEmpty && machineFilter != null)
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text('No jobs for $machineFilter',
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          )
        else
          ...machines.map((machine) {
            final jobs = (byMachine[machine] as List? ?? [])
                .cast<Map<String, dynamic>>();
            return _MachineRow(
                machine: machine,
                jobs: jobs,
                isLast: machine == machines.last);
          }),
      ]),
    );
  }
}

// ── Machine row ───────────────────────────────────────────────────────────────
class _MachineRow extends StatelessWidget {
  final String machine;
  final List<Map<String, dynamic>> jobs;
  final bool isLast;

  const _MachineRow({
    required this.machine,
    required this.jobs,
    required this.isLast,
  });

  static const _shiftStart = 440;
  static const _shiftLen   = 880;

  int _toMin(String? t) {
    if (t == null) return _shiftStart;
    final parts = t.split(':');
    if (parts.length < 2) return _shiftStart;
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: isLast ? null : const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Machine label
        SizedBox(
          width: 80,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(machine,
                style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600,
                  color: AppColors.textDim,
                )),
          ),
        ),
        const SizedBox(width: 12),

        // Right side: Gantt + job list
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Gantt bar (taller, more readable) ──────────────────────
            SizedBox(
              height: 40,
              child: LayoutBuilder(builder: (ctx, constraints) {
                final width = constraints.maxWidth;
                return Stack(children: [
                  // Background track
                  Positioned.fill(child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0EDE6),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  )),
                  // Hour tick marks (every 2 hours)
                  ...List.generate(8, (i) {
                    final min  = (i + 1) * 120; // every 2h from midnight
                    final off  = min - _shiftStart;
                    final x    = off / _shiftLen * width;
                    if (off <= 0 || off >= _shiftLen) return const SizedBox.shrink();
                    return Positioned(
                      left: x, top: 0, bottom: 0,
                      child: Container(width: 0.5, color: AppColors.border),
                    );
                  }),
                  // Job bars
                  ...jobs.map((job) {
                    final s = _toMin(job['start_time'] as String?) - _shiftStart;
                    final e = _toMin(job['end_time']   as String?) - _shiftStart;
                    final left = (s / _shiftLen * width).clamp(0.0, width);
                    final barW = ((e - s) / _shiftLen * width).clamp(2.0, width);
                    final allergen = job['allergen'] as String?;
                    final locked   = job['locked'] as bool? ?? false;
                    final name     = job['product_name'] as String;

                    return Positioned(
                      left: left, width: barW,
                      top: 3, bottom: 3,
                      child: Tooltip(
                        message: '$name\n${job['start_time']} – ${job['end_time']}  ${job['duration_minutes']}m'
                            '${allergen != null ? '\nAllergen $allergen' : ''}',
                        child: Container(
                          decoration: BoxDecoration(
                            color: allergenColor(allergen),
                            borderRadius: BorderRadius.circular(3),
                            border: locked
                                ? Border.all(color: AppColors.accent, width: 1.5)
                                : Border.all(
                                    color: allergenText(allergen).withOpacity(0.3),
                                    width: 0.5),
                          ),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: barW > 50
                              ? Text(
                                  name.length > 12
                                      ? name.substring(0, 10) + '…'
                                      : name,
                                  style: TextStyle(
                                    fontSize: 10, fontWeight: FontWeight.w600,
                                    color: allergenText(allergen),
                                  ),
                                  overflow: TextOverflow.clip,
                                )
                              : null,
                        ),
                      ),
                    );
                  }),
                ]);
              }),
            ),

            const SizedBox(height: 8),

            // ── Job list (readable text) ────────────────────────────────
            ...jobs.map((job) {
              final allergen = job['allergen'] as String?;
              final locked   = job['locked'] as bool? ?? false;
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(children: [
                  // Time
                  Text(
                    '${job['start_time']} – ${job['end_time']}',
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 11, color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Product name
                  Text(
                    job['product_name'] as String,
                    style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w500,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Duration
                  Text('${job['duration_minutes']}m',
                      style: const TextStyle(
                        fontSize: 11, color: AppColors.textMuted,
                      )),
                  const SizedBox(width: 8),
                  // Allergen
                  if (allergen != null) AllergenPill(allergen, fontSize: 10),
                  if (locked) ...[
                    const SizedBox(width: 6),
                    const LockBadge(),
                  ],
                ]),
              );
            }),
          ],
        )),
      ]),
    );
  }
}


// ── Helper widgets ────────────────────────────────────────────────────────────
class _DateField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final VoidCallback onTap;

  const _DateField({
    required this.ctrl,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      child: TextField(
        controller: ctrl,
        readOnly: true,
        onTap: onTap,
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          suffixIcon: IconButton(
            icon: const Icon(Icons.calendar_today, size: 14),
            onPressed: onTap,
            padding: EdgeInsets.zero,
          ),
        ),
        style: const TextStyle(
            fontFamily: 'JetBrainsMono', fontSize: 12),
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(value,
            style: TextStyle(
              fontFamily: 'JetBrainsMono',
              fontSize: 13, fontWeight: FontWeight.w600,
              color: color,
            )),
        const SizedBox(width: 5),
        Text(label, style: AppText.caps),
      ]),
    );
  }
}

class _PlansUsedChip extends StatelessWidget {
  final List<Map<String, dynamic>> plans;
  const _PlansUsedChip({required this.plans});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Plans used:\n${plans.map((p) => '• ${p['plan_name']} (id ${p['plan_id']})').join('\n')}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.infoBg,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.info.withOpacity(0.3)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.layers_outlined,
              size: 12, color: AppColors.info),
          const SizedBox(width: 5),
          Text('${plans.length} plan${plans.length == 1 ? '' : 's'} merged',
              style: const TextStyle(
                fontSize: 11, color: AppColors.info,
                fontWeight: FontWeight.w500,
              )),
        ]),
      ),
    );
  }
}