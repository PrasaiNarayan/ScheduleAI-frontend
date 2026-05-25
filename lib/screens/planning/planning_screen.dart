import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets.dart';

class PlanningScreen extends StatefulWidget {
  const PlanningScreen({super.key});
  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen> {
  List<Plan> _plans = [];
  bool _loading = true;
  String? _error;
  Plan? _selectedPlan;
  PlanAssignmentsResponse? _assignments;
  bool _loadingAssignments = false;
  String _viewMode = 'product'; // 'product', 'machine', 'gantt'

  @override
  void initState() { super.initState(); _loadPlans(); }

  Future<void> _loadPlans() async {
    setState(() { _loading = true; _error = null; });
    try {
      _plans = await Api.getPlans();
      setState(() => _loading = false);
      if (_selectedPlan != null) {
        final updated = _plans.where((p) => p.id == _selectedPlan!.id).toList();
        if (updated.isNotEmpty) { _selectedPlan = updated.first; _loadAssignments(_selectedPlan!); }
      }
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _loadAssignments(Plan plan) async {
    setState(() { _selectedPlan = plan; _loadingAssignments = true; });
    try {
      final a = await Api.getPlanAssignments(plan.id);
      setState(() { _assignments = a; _loadingAssignments = false; });
    } catch (e) {
      setState(() => _loadingAssignments = false);
      if (mounted) showError(context, e.toString());
    }
  }

  Future<void> _createPlan() async {
    final result = await showDialog<bool>(
      context: context, barrierDismissible: false,
      builder: (ctx) => const _CreatePlanDialog(),
    );
    if (result == true) _loadPlans();
  }

  Future<void> _replan() async {
    if (_selectedPlan == null) return;
    setState(() => _loadingAssignments = true);
    try {
      await Api.replan(_selectedPlan!.id);
      showSuccess(context, 'Replan complete');
      _loadPlans();
    } catch (e) {
      setState(() => _loadingAssignments = false);
      showError(context, e.toString());
    }
  }

  Future<void> _toggleLock(Assignment a) async {
    try {
      if (a.locked) {
        await Api.unlockAssignment(_selectedPlan!.id, a.productId);
        showSuccess(context, '${a.productName} unlocked');
      } else {
        await Api.lockAssignment(_selectedPlan!.id, a.productId, '');
        showSuccess(context, '${a.productName} locked');
      }
      _loadAssignments(_selectedPlan!);
    } catch (e) {
      showError(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(children: [
        // Sidebar
        Container(
          width: 280, color: AppColors.surface,
          child: Column(children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border, width: 0.5))),
              child: Row(children: [
                const Text('Plans', style: TextStyle(fontSize: 12,
                    fontWeight: FontWeight.w700, letterSpacing: 0.08, color: AppColors.textMuted)),
                const Spacer(),
                ElevatedButton.icon(icon: const Icon(Icons.add, size: 14),
                    label: const Text('New'), onPressed: _createPlan,
                    style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        textStyle: const TextStyle(fontSize: 12))),
              ]),
            ),
            Expanded(child: _loading
                ? const AppLoading()
                : _error != null ? ErrorBanner(_error!, onRetry: _loadPlans)
                : _plans.isEmpty
                    ? const EmptyState(icon: Icons.calendar_today_outlined, message: 'No plans yet')
                    : ListView.separated(
                        itemCount: _plans.length,
                        separatorBuilder: (_, __) => const Divider(height: 0),
                        itemBuilder: (ctx, i) => _PlanTile(
                          plan: _plans[i],
                          selected: _selectedPlan?.id == _plans[i].id,
                          onTap: () => _loadAssignments(_plans[i]),
                        ))),
          ]),
        ),
        const VerticalDivider(width: 0),
        Expanded(child: _selectedPlan == null
            ? const EmptyState(icon: Icons.event_note_outlined,
                message: 'Select a plan to view its schedule')
            : _buildDetail()),
      ]),
    );
  }

  Widget _buildDetail() {
    final plan   = _selectedPlan!;
    final locked = _assignments?.lockedCount ?? 0;

    return Column(children: [
      // Toolbar
      Container(
        color: AppColors.surface,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(plan.name,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            Text('${plan.startDate}  →  ${plan.endDate}', style: AppText.monoMuted),
          ]),
          const SizedBox(width: 12),
          StatusChip(plan.status),
          if (plan.jobsTotal != null) ...[
            const SizedBox(width: 10),
            Text('${plan.jobsScheduled}/${plan.jobsTotal} products', style: AppText.monoMuted),
          ],
          if (locked > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: AppColors.accentDim,
                  borderRadius: BorderRadius.circular(3)),
              child: Text('$locked locked', style: const TextStyle(
                  fontSize: 10, color: AppColors.locked, fontWeight: FontWeight.w600))),
          ],
          const Spacer(),

          // View toggle
          Container(
            decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(4)),
            child: Row(children: [
              _ViewBtn(label: 'By Product', icon: Icons.inventory_2_outlined,
                  active: _viewMode == 'product',
                  onTap: () => setState(() => _viewMode = 'product')),
              _ViewBtn(label: 'By Machine', icon: Icons.precision_manufacturing_outlined,
                  active: _viewMode == 'machine',
                  onTap: () => setState(() => _viewMode = 'machine')),
              _ViewBtn(label: 'Gantt', icon: Icons.view_timeline_outlined,
                  active: _viewMode == 'gantt',
                  onTap: () => setState(() => _viewMode = 'gantt')),
            ]),
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(icon: const Icon(Icons.refresh, size: 14),
              label: const Text('Replan'),
              onPressed: _loadingAssignments ? null : _replan),
          const SizedBox(width: 8),
          if (plan.status != 'published')
            ElevatedButton.icon(
              icon: const Icon(Icons.check_circle_outline, size: 14),
              label: const Text('Approve'),
              onPressed: () async {
                await Api.publishPlan(plan.id);
                showSuccess(context, 'Plan approved');
                _loadPlans();
              },
            ),
        ]),
      ),

      // Status banner
      if (plan.status == 'published')
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          color: AppColors.infoBg,
          child: const Row(children: [
            Icon(Icons.check_circle_outline, size: 14, color: AppColors.info),
            SizedBox(width: 8),
            Text('This plan is approved — visible on Schedule screen.',
                style: TextStyle(fontSize: 12, color: AppColors.info)),
          ]),
        )
      else if (plan.status == 'solved' || plan.status == 'partial')
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          color: AppColors.surface2,
          child: const Row(children: [
            Icon(Icons.info_outline, size: 14, color: AppColors.textMuted),
            SizedBox(width: 8),
            Text('Draft — not visible on Schedule. Review and click Approve when ready.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ]),
        ),

      const Divider(),

      Expanded(child: _loadingAssignments
          ? const AppLoading(message: 'Loading schedule…')
          : _assignments == null
              ? const EmptyState(message: 'No assignments loaded')
              : _buildAssignments()),
    ]);
  }

  Widget _buildAssignments() {
    final resp = _assignments!;
    if (resp.assignments.isEmpty && resp.unscheduled.isEmpty) {
      return const EmptyState(icon: Icons.event_busy_outlined,
          message: 'No assignments in this plan');
    }

    if (_viewMode == 'gantt') {
      return Column(children: [
        Expanded(child: _GanttView(
            assignments: resp.assignments,
            planId: _selectedPlan!.id,
            onLockChanged: () => _loadAssignments(_selectedPlan!),
        )),
        if (resp.unscheduled.isNotEmpty)
          _UnscheduledPanel(unscheduled: resp.unscheduled),
      ]);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_viewMode == 'product')
          ..._buildProductView(resp)
        else if (_viewMode == 'machine')
          ..._buildMachineView(resp),

        // Unscheduled
        if (resp.unscheduled.isNotEmpty) ...[
          const SizedBox(height: 16),
          _UnscheduledPanel(unscheduled: resp.unscheduled),
        ],
      ]),
    );
  }

  List<Widget> _buildProductView(PlanAssignmentsResponse resp) {
    if (resp.byProduct.isEmpty) {
      // Fallback: group assignments by product manually
      final Map<int, List<Assignment>> byProd = {};
      for (final a in resp.assignments) {
        byProd.putIfAbsent(a.productId, () => []).add(a);
      }
      return byProd.entries.map((e) {
        final steps = e.value..sort((a, b) => (a.stepNumber ?? 0).compareTo(b.stepNumber ?? 0));
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _ProductCard(
            productId: e.key,
            productName: steps.first.productName,
            allergen: steps.first.allergen,
            locked: steps.any((s) => s.locked),
            steps: steps,
            onToggleLock: _toggleLock,
          ),
        );
      }).toList();
    }

    // Group by date
    final Map<String, List<ProductSchedule>> byDate = {};
    for (final ps in resp.byProduct) {
      final dates = ps.steps.map((s) => s.scheduledDate).toSet();
      final firstDate = (dates.toList()..sort()).first;
      byDate.putIfAbsent(firstDate, () => []).add(ps);
    }

    return (byDate.keys.toList()..sort()).map((date) {
      final products = byDate[date]!;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _DateHeader(date: date),
        const SizedBox(height: 8),
        ...products.map((ps) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _ProductCard(
            productId: ps.productId,
            productName: ps.productName,
            allergen: ps.allergen,
            locked: ps.locked,
            steps: ps.steps,
            onToggleLock: _toggleLock,
          ),
        )),
        const SizedBox(height: 8),
      ]);
    }).toList();
  }

  List<Widget> _buildMachineView(PlanAssignmentsResponse resp) {
    return resp.machines.map((machine) {
      final byDate = resp.byMachine[machine] ?? {};
      return _MachineBlock(
        machineName: machine,
        byDate: byDate,
        onToggleLock: _toggleLock,
      );
    }).toList();
  }
}



// ── View toggle button ─────────────────────────────────────────────────────

class _ViewBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  const _ViewBtn({required this.label, required this.icon,
      required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      color: active ? AppColors.accentDim : Colors.transparent,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14,
            color: active ? const Color(0xFF7A4F00) : AppColors.textMuted),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(
          fontSize: 12,
          color: active ? const Color(0xFF7A4F00) : AppColors.textMuted,
          fontWeight: active ? FontWeight.w600 : FontWeight.w400,
        )),
      ]),
    ),
  );
}

// ── Date header ────────────────────────────────────────────────────────────

class _DateHeader extends StatelessWidget {
  final String date;
  const _DateHeader({required this.date});

  String _dow(String d) {
    try {
      final dt = DateTime.parse(d);
      const days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
      return days[dt.weekday - 1];
    } catch (_) { return ''; }
  }

  @override
  Widget build(BuildContext context) {
    final dow = _dow(date);
    return Row(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.accentDim, borderRadius: BorderRadius.circular(3)),
        child: Text(dow, style: const TextStyle(
          fontSize: 10, fontWeight: FontWeight.w700,
          color: Color(0xFF7A4F00)))),
      const SizedBox(width: 8),
      Text(date, style: const TextStyle(
        fontFamily: 'JetBrainsMono', fontSize: 13,
        fontWeight: FontWeight.w600, color: AppColors.text)),
      const SizedBox(width: 12),
      const Expanded(child: Divider()),
    ]);
  }
}

// ── Product card with step timeline ───────────────────────────────────────

class _ProductCard extends StatelessWidget {
  final int productId;
  final String productName;
  final String? allergen;
  final bool locked;
  final List<Assignment> steps;
  final Function(Assignment) onToggleLock;

  const _ProductCard({
    required this.productId,
    required this.productName,
    required this.allergen,
    required this.locked,
    required this.steps,
    required this.onToggleLock,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: locked ? AppColors.accent : AppColors.border,
          width: locked ? 1.5 : 0.5,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Product header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border, width: 0.5))),
          child: Row(children: [
            AllergenPill(allergen),
            const SizedBox(width: 6),
            if (steps.isNotEmpty && steps.first.productPosition != null)
              PositionPill(steps.first.productPosition),
            const SizedBox(width: 10),
            Text(productName, style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(width: 8),
            if (locked) const LockBadge(),
            const Spacer(),
            // Date range across all steps
            if (steps.isNotEmpty) Text(
              _dateRange(),
              style: AppText.monoMuted,
            ),
            const SizedBox(width: 12),
            // Lock toggle (first step represents the product)
            if (steps.isNotEmpty)
              TextButton.icon(
                icon: Icon(locked ? Icons.lock_open : Icons.lock_outline, size: 12),
                label: Text(locked ? 'Unlock' : 'Lock'),
                style: TextButton.styleFrom(
                  foregroundColor: locked ? AppColors.accent : AppColors.textMuted,
                  textStyle: const TextStyle(fontSize: 11),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
                onPressed: () => onToggleLock(steps.first),
              ),
          ]),
        ),

        // Step timeline
        Padding(
          padding: const EdgeInsets.all(14),
          child: _StepTimeline(steps: steps),
        ),
      ]),
    );
  }

  String _dateRange() {
    if (steps.isEmpty) return '';
    final dates = steps.map((s) => s.scheduledDate).toSet().toList()..sort();
    return dates.length == 1 ? dates.first : '${dates.first} – ${dates.last}';
  }
}

// ── Step timeline ──────────────────────────────────────────────────────────

class _StepTimeline extends StatelessWidget {
  final List<Assignment> steps;
  const _StepTimeline({required this.steps});

  @override
  Widget build(BuildContext context) {
    final sorted = [...steps]..sort((a, b) =>
        (a.stepNumber ?? 0).compareTo(b.stepNumber ?? 0));

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (int i = 0; i < sorted.length; i++) ...[
        Expanded(child: _StepBox(step: sorted[i])),
        if (i < sorted.length - 1)
          _StepArrow(
            gapMin: _gapBetween(sorted[i], sorted[i + 1]),
            crossDay: sorted[i].scheduledDate != sorted[i + 1].scheduledDate,
          ),
      ],
    ]);
  }

  int _gapBetween(Assignment a, Assignment b) {
    // Calculate gap in minutes between end of a and start of b
    try {
      final aEnd = _toMin(a.endTime, a.scheduledDate);
      final bStart = _toMin(b.startTime, b.scheduledDate);
      return bStart - aEnd;
    } catch (_) { return 0; }
  }

  int _toMin(String t, String date) {
    final parts = t.split(':');
    final dayOffset = DateTime.parse(date).difference(DateTime.parse(
        steps.map((s) => s.scheduledDate).reduce((a, b) =>
            a.compareTo(b) < 0 ? a : b))).inDays;
    return dayOffset * 1440 + int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }
}

class _StepBox extends StatelessWidget {
  final Assignment step;
  const _StepBox({required this.step});

  @override
  Widget build(BuildContext context) {
    final color = _stepColor(step.stepName);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Step name + machine type
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(3)),
            child: Text(step.stepName ?? '?',
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                    color: Colors.white)),
          ),
          const Spacer(),
          if (step.stepNumber != null)
            Text('Step ${step.stepNumber}',
                style: const TextStyle(fontSize: 9, color: AppColors.textMuted)),
        ]),
        const SizedBox(height: 6),
        // Machine
        Text(step.machineName,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                color: AppColors.textDim)),
        const SizedBox(height: 4),
        // Time
        Text('${step.startTime} – ${step.endTime}',
            style: const TextStyle(fontFamily: 'JetBrainsMono',
                fontSize: 11, color: AppColors.text)),
        const SizedBox(height: 2),
        Row(children: [
          Text('${step.durationMinutes}m',
              style: AppText.monoMuted),
          if (step.scheduledDate.isNotEmpty) ...[
            const SizedBox(width: 6),
            Text(step.scheduledDate.substring(5), // MM-DD
                style: const TextStyle(fontSize: 9, color: AppColors.textMuted,
                    fontFamily: 'JetBrainsMono')),
          ],
        ]),
      ]),
    );
  }

  Color _stepColor(String? stepName) {
    switch (stepName?.toLowerCase()) {
      case 'mix':
      case 'prepare': return const Color(0xFF2196F3);
      case 'bake':    return const Color(0xFFFF5722);
      case 'fry':     return const Color(0xFFFF9800);
      case 'pack':    return const Color(0xFF4CAF50);
      default:        return AppColors.textDim;
    }
  }
}

class _StepArrow extends StatelessWidget {
  final int gapMin;
  final bool crossDay;
  const _StepArrow({required this.gapMin, required this.crossDay});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center, children: [
        const SizedBox(height: 20),
        const Icon(Icons.arrow_forward, size: 14, color: AppColors.textMuted),
        if (gapMin > 0) Text('${gapMin}m wait',
            style: const TextStyle(fontSize: 8, color: AppColors.textMuted)),
        if (crossDay) const Text('next day',
            style: TextStyle(fontSize: 8, color: AppColors.accent,
                fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

// ── Machine block (existing view) ──────────────────────────────────────────

class _MachineBlock extends StatelessWidget {
  final String machineName;
  final Map<String, List<Assignment>> byDate;
  final Function(Assignment) onToggleLock;

  const _MachineBlock({
    required this.machineName,
    required this.byDate,
    required this.onToggleLock,
  });

  @override
  Widget build(BuildContext context) {
    final sortedDates = byDate.keys.toList()..sort();
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: const BoxDecoration(
            color: AppColors.borderDark,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(6), topRight: Radius.circular(6))),
          child: Text(machineName, style: const TextStyle(
            fontFamily: 'JetBrainsMono', fontSize: 11,
            fontWeight: FontWeight.w700, letterSpacing: 0.1,
            color: Color(0xFFF5F3EE))),
        ),
        ...sortedDates.map((date) {
          final jobs = byDate[date] ?? [];
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              color: AppColors.surface2,
              child: Row(children: [
                Text(date, style: AppText.mono),
                const SizedBox(width: 8),
                Text('${jobs.length} job${jobs.length == 1 ? '' : 's'}',
                    style: AppText.monoMuted),
              ]),
            ),
            _MiniGantt(jobs: jobs),
            _JobTable(jobs: jobs, onToggleLock: onToggleLock),
            const Divider(height: 0),
          ]);
        }),
      ]),
    );
  }
}

class _MiniGantt extends StatelessWidget {
  final List<Assignment> jobs;
  const _MiniGantt({required this.jobs});
  static const _shiftStart = 440;
  static const _shiftLen   = 880;

  int _toMin(String t) {
    final parts = t.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: LayoutBuilder(builder: (ctx, constraints) {
        final width = constraints.maxWidth;
        return Stack(children: [
          Positioned.fill(child: Container(
            decoration: BoxDecoration(color: AppColors.surface2,
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: AppColors.border, width: 0.5)))),
          ...jobs.map((job) {
            final s = _toMin(job.startTime) - _shiftStart;
            final e = _toMin(job.endTime)   - _shiftStart;
            final left = (s / _shiftLen * width).clamp(0.0, width);
            final barW = ((e - s) / _shiftLen * width).clamp(2.0, width);
            return Positioned(
              left: left, width: barW, top: 2, bottom: 2,
              child: Tooltip(
                message: '${job.productName} (${job.stepName ?? ''}) ${job.startTime}–${job.endTime}',
                child: Container(
                  decoration: BoxDecoration(
                    color: allergenColor(job.allergen),
                    borderRadius: BorderRadius.circular(2),
                    border: job.locked
                        ? Border.all(color: AppColors.accent, width: 1.5) : null),
                  alignment: Alignment.center,
                  child: barW > 40
                      ? Text('${job.productName.split(' ').first} ${job.stepName ?? ''}',
                            style: TextStyle(fontSize: 7, fontWeight: FontWeight.w700,
                                color: allergenText(job.allergen)),
                            overflow: TextOverflow.clip)
                      : null,
                ),
              ),
            );
          }),
        ]);
      }),
    );
  }
}

class _JobTable extends StatelessWidget {
  final List<Assignment> jobs;
  final Function(Assignment) onToggleLock;
  const _JobTable({required this.jobs, required this.onToggleLock});

  @override
  Widget build(BuildContext context) {
    return Table(
      columnWidths: const {
        0: FixedColumnWidth(28),
        1: FlexColumnWidth(3),
        2: FixedColumnWidth(70),
        3: FixedColumnWidth(60),
        4: FixedColumnWidth(60),
        5: FixedColumnWidth(44),
        6: FixedColumnWidth(50),
        7: FixedColumnWidth(60),
        8: FixedColumnWidth(90),
      },
      children: [
        TableRow(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border, width: 0.5))),
          children: ['#','Product / Step','Time','Start','End','Dur','Allg','Pos','']
              .map((h) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Text(h, style: AppText.caps)))
              .toList(),
        ),
        ...jobs.asMap().entries.map((entry) {
          final i = entry.key; final a = entry.value;
          return TableRow(
            decoration: BoxDecoration(
              color: a.locked ? AppColors.accentDim.withOpacity(0.3) : null),
            children: [
              Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Text('${i+1}', style: AppText.monoMuted)),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    if (a.locked) ...[const LockBadge(), const SizedBox(width: 6)],
                    Flexible(child: Text(a.productName,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500))),
                  ]),
                  if (a.stepName != null)
                    Text(a.stepName!, style: const TextStyle(
                        fontSize: 10, color: AppColors.textMuted)),
                ])),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Text('${a.startTime}–${a.endTime}',
                    style: const TextStyle(fontFamily: 'JetBrainsMono',
                        fontSize: 10, color: AppColors.textDim))),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Text(a.startTime, style: AppText.mono)),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Text(a.endTime, style: AppText.mono)),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Text('${a.durationMinutes}m', style: AppText.monoMuted)),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: AllergenPill(a.allergen, fontSize: 10)),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: PositionPill(a.productPosition, fontSize: 10)),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: TextButton.icon(
                  icon: Icon(a.locked ? Icons.lock_open : Icons.lock_outline, size: 12),
                  label: Text(a.locked ? 'Unlock' : 'Lock'),
                  style: TextButton.styleFrom(
                    foregroundColor: a.locked ? AppColors.accent : AppColors.textMuted,
                    textStyle: const TextStyle(fontSize: 11),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4)),
                  onPressed: () => onToggleLock(a))),
            ],
          );
        }),
      ],
    );
  }
}

// ── Unscheduled panel ──────────────────────────────────────────────────────

class _UnscheduledPanel extends StatelessWidget {
  final List<Map<String, dynamic>> unscheduled;
  const _UnscheduledPanel({required this.unscheduled});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.errBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFFCA5A5), width: 0.5)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            const Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.err),
            const SizedBox(width: 8),
            Text('${unscheduled.length} unscheduled product${unscheduled.length == 1 ? '' : 's'}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                    color: AppColors.err)),
            const SizedBox(width: 8),
            const Text('— could not fit in the planning window',
                style: TextStyle(fontSize: 12, color: AppColors.err)),
          ])),
        const Divider(height: 0, color: Color(0xFFFCA5A5)),
        ...unscheduled.map((u) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(children: [
            Expanded(flex: 3, child: Text(u['product_name']?.toString() ?? '?',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500,
                    color: AppColors.err))),
            Expanded(flex: 2, child: Text(u['deadline']?.toString() ?? '—',
                style: AppText.monoMuted)),
            Expanded(flex: 3, child: Text(u['reason']?.toString() ?? '',
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted))),
          ]),
        )),
      ]),
    );
  }
}

// ── Plan tile ──────────────────────────────────────────────────────────────

class _PlanTile extends StatelessWidget {
  final Plan plan;
  final bool selected;
  final VoidCallback onTap;
  const _PlanTile({required this.plan, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: selected ? AppColors.accentDim : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(plan.name, style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w500,
              color: selected ? const Color(0xFF7A4F00) : AppColors.text))),
            StatusChip(plan.status),
          ]),
          const SizedBox(height: 4),
          Text('${plan.startDate} – ${plan.endDate}', style: AppText.monoMuted),
          const SizedBox(height: 4),
          if (plan.jobsTotal != null && plan.jobsTotal! > 0) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: plan.progressPct,
                backgroundColor: AppColors.border,
                valueColor: AlwaysStoppedAnimation(planStatusColor(plan.status)),
                minHeight: 3)),
            const SizedBox(height: 3),
            Text(plan.progressText, style: AppText.monoMuted),
          ],
        ]),
      ),
    );
  }
}

// ── Create plan dialog ─────────────────────────────────────────────────────

class _CreatePlanDialog extends StatefulWidget {
  const _CreatePlanDialog();
  @override
  State<_CreatePlanDialog> createState() => _CreatePlanDialogState();
}

class _CreatePlanDialogState extends State<_CreatePlanDialog> {
  final _formKey   = GlobalKey<FormState>();
  final _name      = TextEditingController(text: 'Plan');
  final _startDate = TextEditingController(
      text: DateTime.now().toIso8601String().substring(0, 10));
  final _endDate   = TextEditingController(
      text: DateTime.now().add(const Duration(days: 6))
          .toIso8601String().substring(0, 10));
  final _allergenOrder = TextEditingController(text: 'A,B,C,D,E,F');
  int _timeLimit = 60;
  bool _solving  = false;

  @override
  void dispose() {
    _name.dispose(); _startDate.dispose();
    _endDate.dispose(); _allergenOrder.dispose();
    super.dispose();
  }

  Future<void> _solve() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _solving = true);
    try {
      final result = await Api.createPlan(
        name: _name.text.trim(),
        startDate: _startDate.text.trim(),
        endDate: _endDate.text.trim(),
        allergenOrder: _allergenOrder.text.trim(),
        timeLimitSeconds: _timeLimit,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
      showSuccess(context, result['message']?.toString() ?? 'Plan created');
    } catch (e) {
      setState(() => _solving = false);
      if (mounted) showError(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(key: _formKey, child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              const Text('Create & solve plan',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const Spacer(),
              IconButton(icon: const Icon(Icons.close, size: 18),
                  onPressed: () => Navigator.pop(context, false)),
            ]),
            const SizedBox(height: 20),
            TextFormField(controller: _name,
                decoration: const InputDecoration(labelText: 'Plan name')),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: TextFormField(controller: _startDate,
                  decoration: const InputDecoration(labelText: 'Start date *'),
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null)),
              const SizedBox(width: 12),
              Expanded(child: TextFormField(controller: _endDate,
                  decoration: const InputDecoration(labelText: 'End date *'),
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null)),
            ]),
            const SizedBox(height: 14),
            TextFormField(controller: _allergenOrder,
                decoration: const InputDecoration(labelText: 'Allergen order',
                    hintText: 'A,B,C,D,E,F')),
            const SizedBox(height: 14),
            Row(children: [
              const Text('Solve time limit:', style: TextStyle(fontSize: 13)),
              const SizedBox(width: 12),
              Text('${_timeLimit}s', style: const TextStyle(
                  fontFamily: 'JetBrainsMono', fontSize: 14, fontWeight: FontWeight.w500)),
              Expanded(child: Slider(
                value: _timeLimit.toDouble(), min: 10, max: 300, divisions: 29,
                activeColor: AppColors.accent,
                onChanged: (v) => setState(() => _timeLimit = v.round()))),
            ]),
            const SizedBox(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              OutlinedButton(onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel')),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                icon: _solving
                    ? const SizedBox(width: 14, height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.play_arrow, size: 16),
                label: Text(_solving ? 'Solving…' : 'Solve schedule'),
                onPressed: _solving ? null : _solve),
            ]),
          ])),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// GANTT VIEW
// ══════════════════════════════════════════════════════════════════════════════

class _GanttView extends StatefulWidget {
  final List<Assignment> assignments;
  final int planId;
  final VoidCallback onLockChanged;  // reload assignments after lock
  const _GanttView({
    required this.assignments,
    required this.planId,
    required this.onLockChanged,
  });

  @override
  State<_GanttView> createState() => _GanttViewState();
}

class _GanttViewState extends State<_GanttView> {
  String _stepFilter     = 'all';
  String _allergenFilter = 'all';
  bool   _lockingBusy    = false;

  // Date range lock controls
  String? _lockFrom;
  String? _lockTo;

  static const _shiftStart = 440;
  static const _shiftEnd   = 1320;
  static const _dayLen     = 880;

  static const _stepColors = {
    'Mix':     Color(0xFF5B9BD5),
    'Prepare': Color(0xFF5B9BD5),
    'Bake':    Color(0xFFE05C2A),
    'Fry':     Color(0xFFF5A623),
    'Pack':    Color(0xFF4CAF50),
  };
  static const _stepBg = {
    'Mix':     Color(0xFFDCECF9),
    'Prepare': Color(0xFFDCECF9),
    'Bake':    Color(0xFFFADDD3),
    'Fry':     Color(0xFFFEF0D5),
    'Pack':    Color(0xFFDCF0DC),
  };

  int _toMin(String t) {
    final p = t.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  List<String> get _dates {
    final s = widget.assignments.map((a) => a.scheduledDate).toSet().toList();
    s.sort();
    return s;
  }

  List<String> get _machines {
    final s = widget.assignments.map((a) => a.machineName).toSet().toList();
    s.sort();
    return s;
  }

  List<Assignment> get _filtered {
    return widget.assignments.where((a) {
      final stepOk = _stepFilter == 'all' ||
          (_stepFilter == 'Mix' && (a.stepName == 'Mix' || a.stepName == 'Prepare')) ||
          a.stepName == _stepFilter;
      final alOk = _allergenFilter == 'all' ||
          (_allergenFilter == 'none' && (a.allergen == null || a.allergen!.isEmpty)) ||
          a.allergen == _allergenFilter;
      return stepOk && alOk;
    }).toList();
  }

  String _dayLabel(String d) {
    try {
      final dt = DateTime.parse(d);
      const days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
      return '${days[dt.weekday - 1]} ${d.substring(5)}';
    } catch (_) { return d.substring(5); }
  }

  // ── Lock actions ──────────────────────────────────────────────────────────

  Future<void> _softLockProduct(Assignment a, bool lock) async {
    setState(() => _lockingBusy = true);
    try {
      if (lock) {
        await Api.softLockProduct(widget.planId, a.productId, 'Soft locked via Gantt');
        showSuccess(context,
            '${a.productName} soft-locked to ${a.scheduledDate.substring(5)} — time flexible');
      } else {
        await Api.softUnlockProduct(widget.planId, a.productId);
        showSuccess(context, '${a.productName} soft-lock removed');
      }
      widget.onLockChanged();
    } catch (e) {
      if (mounted) showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _lockingBusy = false);
    }
  }

  Future<void> _lockStep(Assignment a, bool lock) async {
    setState(() => _lockingBusy = true);
    try {
      if (lock) {
        await Api.lockStep(widget.planId, a.id, 'Locked via Gantt');
        showSuccess(context, '${a.productName} ${a.stepName} locked');
      } else {
        await Api.unlockStep(widget.planId, a.id);
        showSuccess(context, '${a.productName} ${a.stepName} unlocked');
      }
      widget.onLockChanged();
    } catch (e) {
      if (mounted) showError(context,
          'Lock failed (plan=${widget.planId} assignment=${a.id}): $e');
    } finally {
      if (mounted) setState(() => _lockingBusy = false);
    }
  }

  Future<void> _lockProduct(Assignment a, bool lock) async {
    setState(() => _lockingBusy = true);
    try {
      if (lock) {
        await Api.lockProduct(widget.planId, a.productId, 'Locked via Gantt');
        showSuccess(context, 'All steps of ${a.productName} locked');
      } else {
        await Api.unlockProduct(widget.planId, a.productId);
        showSuccess(context, 'All steps of ${a.productName} unlocked');
      }
      widget.onLockChanged();
    } catch (e) {
      if (mounted) showError(context,
          'Lock failed (plan=${widget.planId} product=${a.productId}): $e');
    } finally {
      if (mounted) setState(() => _lockingBusy = false);
    }
  }

  Future<void> _lockDateRange(bool lock) async {
    if (_lockFrom == null || _lockTo == null) {
      showError(context, 'Select both From and To dates');
      return;
    }
    setState(() => _lockingBusy = true);
    try {
      final result = await Api.lockDateRange(
        widget.planId, _lockFrom!, _lockTo!,
        locked: lock,
        reason: lock ? 'Date range locked via Gantt' : '',
      );
      final rows = result['rows'] ?? 0;
      if (mounted) {
        showSuccess(context,
          lock ? '$rows assignments locked ($_lockFrom → $_lockTo)'
               : '$rows assignments unlocked ($_lockFrom → $_lockTo)');
      }
      widget.onLockChanged();
    } catch (e) {
      if (mounted) showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _lockingBusy = false);
    }
  }

  // Show lock popup when bar is tapped
  void _showLockPopup(BuildContext context, Assignment a, Offset position) {
    final locked = a.locked;
    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
          position.dx, position.dy, position.dx + 1, position.dy + 1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      items: <PopupMenuEntry<String>>[
        // Header
        PopupMenuItem<String>(
          enabled: false,
          height: 44,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.productName,
                style: const TextStyle(fontWeight: FontWeight.w700,
                    fontSize: 13, color: AppColors.text)),
            Text('${a.stepName} · ${a.startTime}–${a.endTime}',
                style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
          ]),
        ),
        const PopupMenuDivider() as PopupMenuEntry<String>,
        // Lock/unlock this step
        PopupMenuItem<String>(
          value: 'step',
          child: Row(children: [
            Icon(locked ? Icons.lock_open_outlined : Icons.lock_outlined,
                size: 16, color: const Color(0xFF0369A1)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(locked ? 'Unlock this step' : 'Lock this step',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              Text('Only ${a.stepName} on ${a.scheduledDate.substring(5)}',
                  style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
            ]),
          ]),
        ),
        // Lock/unlock all steps of product
        PopupMenuItem<String>(
          value: 'product',
          child: Row(children: [
            Icon(locked ? Icons.lock_open_outlined : Icons.inventory_2_outlined,
                size: 16, color: const Color(0xFFD97706)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(locked ? 'Unlock all steps' : 'Lock all steps (exact time)',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              Text('All steps fixed — same time, same machine',
                  style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
            ]),
          ]),
        ),
        // Soft lock — day fixed, time flexible
        PopupMenuItem<String>(
          value: 'soft',
          child: Row(children: [
            Icon(locked ? Icons.lock_open_outlined : Icons.lock_clock_outlined,
                size: 16, color: const Color(0xFF7C3AED)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(locked ? 'Remove soft lock' : 'Soft lock (day only)',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              Text('Stays on ${a.scheduledDate.substring(5)}, time can change',
                  style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
            ]),
          ]),
        ),
      ],
    ).then((value) {
      if (value == 'step')      _lockStep(a, !locked);
      if (value == 'product')   _lockProduct(a, !locked);
      if (value == 'soft')      _softLockProduct(a, !locked);
    });
  }

  // ── Date range picker ─────────────────────────────────────────────────────

  Future<void> _pickDate(bool isFrom) async {
    final dates = _dates;
    final first = dates.isNotEmpty ? DateTime.parse(dates.first) : DateTime.now();
    final last  = dates.isNotEmpty ? DateTime.parse(dates.last)  : DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: first,
      firstDate: first,
      lastDate: last,
    );
    if (picked != null) {
      setState(() {
        final s = picked.toIso8601String().substring(0, 10);
        if (isFrom) _lockFrom = s;
        else         _lockTo   = s;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dates    = _dates;
    final machines = _machines;
    final filtered = _filtered;
    final total    = dates.length * _dayLen;
    final lockedCount = widget.assignments.where((a) => a.locked).length;

    return Column(children: [
      // ── Top bar: filters + lock summary ──────────────────────────────────
      Container(
        color: AppColors.surface,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Wrap(spacing: 8, runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
          // Step filters
          const Text('Step:', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ..._stepBtns(),
          const SizedBox(width: 12),

          // Allergen filters
          const Text('Allergen:', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ..._allergenBtns(),

          const SizedBox(width: 16),

          // Lock count badge
          if (lockedCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.accentDim,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.accent),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.lock, size: 12, color: AppColors.accent),
                const SizedBox(width: 4),
                Text('$lockedCount locked',
                    style: const TextStyle(fontSize: 11,
                        fontWeight: FontWeight.w600, color: AppColors.accent)),
              ]),
            ),

          // Legend
          ..._stepColors.entries.map((e) => Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 10, height: 10,
                decoration: BoxDecoration(color: e.value,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 4),
            Text(e.key, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
          ])),

          // Lock scope legend
          const SizedBox(width: 8),
          _scopeLegend(const Color(0xFF0369A1), 'Step lock'),
          _scopeLegend(const Color(0xFFD97706), 'Product lock'),
          _scopeLegend(const Color(0xFF991B1B), 'Date lock'),
          _scopeLegend(const Color(0xFF7C3AED), 'Soft lock'),
        ]),
      ),

      // ── Date range lock bar ───────────────────────────────────────────────
      Container(
        color: AppColors.surface2,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(children: [
          const Icon(Icons.date_range_outlined, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 8),
          const Text('Lock dates:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500,
                  color: AppColors.textDim)),
          const SizedBox(width: 10),
          _DatePickerBtn(
            label: _lockFrom ?? 'From',
            onTap: () => _pickDate(true),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text('→', style: TextStyle(color: AppColors.textMuted)),
          ),
          _DatePickerBtn(
            label: _lockTo ?? 'To',
            onTap: () => _pickDate(false),
          ),
          const SizedBox(width: 12),
          _LockActionBtn(
            label: 'Lock range',
            icon: Icons.lock_outlined,
            color: const Color(0xFF991B1B),
            busy: _lockingBusy,
            onTap: () => _lockDateRange(true),
          ),
          const SizedBox(width: 8),
          _LockActionBtn(
            label: 'Unlock range',
            icon: Icons.lock_open_outlined,
            color: AppColors.textMuted,
            busy: _lockingBusy,
            onTap: () => _lockDateRange(false),
          ),
          const Spacer(),
          if (_lockingBusy)
            const SizedBox(width: 16, height: 16,
                child: CircularProgressIndicator(strokeWidth: 2)),
        ]),
      ),
      const Divider(height: 0),

      // ── Gantt chart ───────────────────────────────────────────────────────
      Expanded(
        child: SingleChildScrollView(
          child: Column(children: [
            // Date header
            Row(children: [
              const SizedBox(width: 100),
              ...dates.map((d) => Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppColors.border, width: 0.5),
                      right: BorderSide(color: AppColors.border, width: 0.5),
                    ),
                  ),
                  child: Text(_dayLabel(d),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                        color: AppColors.textDim)),
                ),
              )),
            ]),

            // Time ticks
            Row(children: [
              const SizedBox(width: 100),
              Expanded(child: _TimeTicks(dates: dates)),
            ]),
            const Divider(height: 0),

            // Machine rows
            ...machines.map((machine) {
              final machJobs = filtered
                  .where((a) => a.machineName == machine)
                  .toList();

              return Container(
                height: 80,
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.border, width: 0.5))),
                child: Row(children: [
                  // Machine label
                  SizedBox(
                    width: 100,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(machine,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                            color: AppColors.textDim, fontFamily: 'JetBrainsMono')),
                    ),
                  ),
                  // Bars
                  Expanded(
                    child: LayoutBuilder(builder: (ctx, constraints) {
                      final width = constraints.maxWidth;
                      return Stack(clipBehavior: Clip.hardEdge, children: [
                        Positioned.fill(child: Container(
                            color: AppColors.surface2.withOpacity(0.4))),
                        ...List.generate(dates.length - 1, (i) {
                          final x = ((i + 1) / dates.length) * width;
                          return Positioned(left: x, top: 0, bottom: 0,
                              child: Container(width: 0.5, color: AppColors.border));
                        }),
                        ...machJobs.map((a) {
                          final dIdx = dates.indexOf(a.scheduledDate);
                          if (dIdx < 0) return const SizedBox.shrink();
                          final sMin = _toMin(a.startTime) - _shiftStart;
                          final eMin = _toMin(a.endTime)   - _shiftStart;
                          final left = ((dIdx * _dayLen + sMin) / total * width)
                              .clamp(0.0, width);
                          final barW = (((eMin - sMin) / total) * width)
                              .clamp(2.0, width);
                          final color = _stepColors[a.stepName]
                              ?? const Color(0xFF888888);
                          final bgCol = _stepBg[a.stepName]
                              ?? const Color(0xFFEEEEEE);

                          // Lock visual: thick coloured border + lock icon
                          final lockBorder = a.locked
                              ? Border.all(color: a.lockColor, width: 2.5)
                              : Border.all(color: color, width: 1.5);

                          return Positioned(
                            left: left, width: barW,
                            top: 8, bottom: 8,
                            child: Tooltip(
                              richMessage: TextSpan(children: [
                                TextSpan(text: '${a.productName}\n',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13, color: Colors.white)),
                                if (a.orderNumber != null)
                                  TextSpan(text: '${a.orderNumber}\n',
                                      style: const TextStyle(fontSize: 11,
                                          color: Color(0xFFD97706))),
                                TextSpan(
                                    text: '${a.stepName}  ·  ${a.machineName}\n',
                                    style: const TextStyle(fontSize: 11,
                                        color: Color(0xFFCCCCCC))),
                                TextSpan(
                                    text: '${a.scheduledDate.substring(5)}'
                                        '  ${a.startTime}–${a.endTime}'
                                        '  (${a.durationMinutes}min)\n',
                                    style: const TextStyle(fontSize: 11,
                                        fontFamily: 'JetBrainsMono',
                                        color: Color(0xFFAAAAAA))),
                                if (a.hasAllergen)
                                  TextSpan(
                                      text: 'Allergen ${a.allergen}\n',
                                      style: const TextStyle(fontSize: 11,
                                          color: Color(0xFFD97706))),
                                if (a.productPosition != null)
                                  TextSpan(
                                      text: a.productPosition == 'first'
                                          ? '▲ First only\n'
                                          : '▼ Last only\n',
                                      style: const TextStyle(fontSize: 11,
                                          color: Color(0xFFBB86FC))),
                                if (a.locked)
                                  TextSpan(
                                      text: '🔒 ${a.lockLabel}'
                                          '${a.lockReason != null ? "  — ${a.lockReason}" : ""}\n',
                                      style: const TextStyle(fontSize: 10,
                                          color: Color(0xFFAAAAAA))),
                              ]),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E1E2E),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                    color: const Color(0xFF444466), width: 0.5)),
                              preferBelow: false,
                              waitDuration: const Duration(milliseconds: 400),
                              child: GestureDetector(
                                onTapDown: (details) {
                                  final pos = details.globalPosition;
                                  _showLockPopup(context, a, pos);
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: a.locked
                                        ? bgCol.withOpacity(0.7) : bgCol,
                                    borderRadius: BorderRadius.circular(3),
                                    border: lockBorder,
                                  ),
                                  alignment: Alignment.center,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 2),
                                  child: barW > 20 ? Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (a.locked)
                                        Icon(Icons.lock, size: 8,
                                            color: a.lockColor),
                                      if (a.isFirst)
                                        const Text('▲', style: TextStyle(
                                            fontSize: 7,
                                            color: Color(0xFF7C3AED),
                                            fontWeight: FontWeight.w900)),
                                      if (a.isLast)
                                        const Text('▼', style: TextStyle(
                                            fontSize: 7,
                                            color: Color(0xFF7C3AED),
                                            fontWeight: FontWeight.w900)),
                                      if (barW > 35) Text(
                                        a.stepName ?? '',
                                        style: TextStyle(fontSize: 7,
                                            color: color.withOpacity(0.75)),
                                        maxLines: 1,
                                        overflow: TextOverflow.clip,
                                      ),
                                      Text(
                                        _shortProductName(a.productName),
                                        style: TextStyle(fontSize: 9,
                                            fontWeight: FontWeight.w700,
                                            color: color),
                                        maxLines: 1,
                                        overflow: TextOverflow.clip,
                                      ),
                                    ],
                                  ) : null,
                                ),
                              ),
                            ),
                          );
                        }),
                      ]);
                    }),
                  ),
                ]),
              );
            }),
          ]),
        ),
      ),
    ]);
  }

  Widget _scopeLegend(Color c, String label) => Row(
      mainAxisSize: MainAxisSize.min, children: [
    Icon(Icons.lock, size: 10, color: c),
    const SizedBox(width: 3),
    Text(label, style: TextStyle(fontSize: 9, color: c)),
    const SizedBox(width: 8),
  ]);

  String _shortProductName(String name) {
    final words = name.split(' ');
    if (words.length == 1) return name.substring(0, name.length.clamp(0, 7));
    if (words[0].length <= 7) return words[0];
    return words.map((w) => w[0]).join('').toUpperCase();
  }

  String _shortName(String name) {
    final words = name.split(' ');
    return words.length > 1
        ? '${words[0][0]}${words[1][0]}'.toUpperCase()
        : name.substring(0, name.length.clamp(0, 3));
  }

  List<Widget> _stepBtns() => [
    _FilterChip(label: 'All',  active: _stepFilter == 'all',
        onTap: () => setState(() => _stepFilter = 'all')),
    _FilterChip(label: 'Mix',  active: _stepFilter == 'Mix',
        onTap: () => setState(() => _stepFilter = 'Mix')),
    _FilterChip(label: 'Bake', active: _stepFilter == 'Bake',
        onTap: () => setState(() => _stepFilter = 'Bake')),
    _FilterChip(label: 'Fry',  active: _stepFilter == 'Fry',
        onTap: () => setState(() => _stepFilter = 'Fry')),
    _FilterChip(label: 'Pack', active: _stepFilter == 'Pack',
        onTap: () => setState(() => _stepFilter = 'Pack')),
  ];

  List<Widget> _allergenBtns() => [
    _FilterChip(label: 'All',  active: _allergenFilter == 'all',
        onTap: () => setState(() => _allergenFilter = 'all')),
    _FilterChip(label: 'A',    active: _allergenFilter == 'A',
        onTap: () => setState(() => _allergenFilter = 'A')),
    _FilterChip(label: 'B',    active: _allergenFilter == 'B',
        onTap: () => setState(() => _allergenFilter = 'B')),
    _FilterChip(label: 'None', active: _allergenFilter == 'none',
        onTap: () => setState(() => _allergenFilter = 'none')),
  ];
}

// ── Supporting widgets ────────────────────────────────────────────────────────

class _DatePickerBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _DatePickerBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(4),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.calendar_today_outlined, size: 13,
            color: AppColors.textMuted),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12,
            fontFamily: 'JetBrainsMono', color: AppColors.textDim)),
      ]),
    ),
  );
}

class _LockActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool busy;
  final VoidCallback onTap;
  const _LockActionBtn({required this.label, required this.icon,
      required this.color, required this.busy, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: busy ? null : onTap,
    borderRadius: BorderRadius.circular(4),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        border: Border.all(color: color.withOpacity(0.4)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(fontSize: 12,
            fontWeight: FontWeight.w500, color: color)),
      ]),
    ),
  );
}

class _TimeTicks extends StatelessWidget {
  final List<String> dates;
  const _TimeTicks({required this.dates});

  @override
  Widget build(BuildContext context) {
    const ticks = ['07:20','09:00','11:00','13:00','15:00','17:00','19:00','21:00','22:00'];
    const shiftStart = 440;
    const shiftLen   = 880;
    final total = dates.length * shiftLen;

    return SizedBox(
      height: 22,
      child: LayoutBuilder(builder: (ctx, constraints) {
        final width = constraints.maxWidth;
        return Stack(children: [
          ...dates.asMap().entries.expand((de) {
            return ticks.map((t) {
              final parts = t.split(':');
              final min = int.parse(parts[0]) * 60 + int.parse(parts[1]);
              final off = min - shiftStart;
              if (off < 0 || off > shiftLen) return const SizedBox.shrink();
              final x = ((de.key * shiftLen + off) / total * width);
              return Positioned(
                left: x - 14,
                width: 28,
                top: 0,
                child: Text(t,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 8, color: AppColors.textMuted,
                    fontFamily: 'JetBrainsMono')),
              );
            });
          }),
        ]);
      }),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: active ? AppColors.accentDim : Colors.transparent,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(
            color: active ? AppColors.accent : AppColors.border,
            width: active ? 1 : 0.5,
          ),
        ),
        child: Text(label, style: TextStyle(
          fontSize: 11,
          fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          color: active ? const Color(0xFF7A4F00) : AppColors.textMuted,
        )),
      ),
    );
  }
}