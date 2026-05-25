import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        // ── Tab bar ───────────────────────────────────────────────────────
        Container(
          color: AppColors.surface,
          child: TabBar(
            controller: _tabs,
            isScrollable: false,
            labelColor: AppColors.text,
            unselectedLabelColor: AppColors.textMuted,
            indicatorColor: AppColors.accent,
            indicatorWeight: 2,
            labelStyle: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600),
            unselectedLabelStyle:
                const TextStyle(fontSize: 13, fontWeight: FontWeight.w400),
            tabs: const [
              Tab(icon: Icon(Icons.precision_manufacturing_outlined, size: 16),
                  text: 'Machines'),
              Tab(icon: Icon(Icons.beach_access_outlined, size: 16),
                  text: 'Holidays'),
              Tab(icon: Icon(Icons.schedule_outlined, size: 16),
                  text: 'Shift overrides'),
            ],
          ),
        ),
        const Divider(),

        // ── Tab content ───────────────────────────────────────────────────
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: const [
              _MachinesTab(),
              _HolidaysTab(),
              _OverridesTab(),
            ],
          ),
        ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// MACHINES TAB
// ══════════════════════════════════════════════════════════════════════════════

class _MachinesTab extends StatefulWidget {
  const _MachinesTab();

  @override
  State<_MachinesTab> createState() => _MachinesTabState();
}

class _MachinesTabState extends State<_MachinesTab> {
  List<Machine> _machines = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      _machines = await Api.getMachines(activeOnly: false);
      setState(() => _loading = false);
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _showDialog([Machine? machine]) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _MachineDialog(machine: machine),
    );
    if (result == true) _load();
  }

  Future<void> _deactivate(Machine m) async {
    final ok = await showConfirmDialog(context,
        title: 'Deactivate machine',
        message: 'Deactivate "${m.name}"? It will not appear in planning.',
        confirmLabel: 'Deactivate',
        destructive: true);
    if (!ok) return;
    try {
      await Api.updateMachine(m.id, {'active': false});
      if (!mounted) return;
      showSuccess(context, '${m.name} deactivated');
      _load();
    } catch (e) {
      if (!mounted) return;
      if (mounted) showError(context, e.toString());
    }
  }

  Future<void> _delete(Machine m) async {
    final ok = await showConfirmDialog(context,
        title: 'Delete machine permanently',
        message:
            'Permanently delete "${m.name}"? This cannot be undone.',
        confirmLabel: 'Delete permanently',
        destructive: true);
    if (!ok) return;
    try {
      await Api.deleteMachine(m.id);
      if (!mounted) return;
      showSuccess(context, '${m.name} deleted');
      _load();
    } catch (e) {
      if (!mounted) return;
      showError(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return _TabScaffold(
      title: 'Machines',
      count: _machines.where((m) => m.active).length,
      countLabel: 'active',
      action: ElevatedButton.icon(
        icon: const Icon(Icons.add, size: 16),
        label: const Text('Add machine'),
        onPressed: () => _showDialog(),
      ),
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: _machines.isEmpty,
      emptyWidget: EmptyState(
        icon: Icons.precision_manufacturing_outlined,
        message: 'No machines configured',
        action: ElevatedButton.icon(
          icon: const Icon(Icons.add, size: 16),
          label: const Text('Add machine'),
          onPressed: () => _showDialog(),
        ),
      ),
      child: Column(children: [
        // Header row
        _tableHeader(const ['Name', 'Default shift', 'Status', '']),
        const Divider(height: 0),
        // Rows
        ..._machines.map((m) => Column(children: [
          InkWell(
            onTap: () => _showDialog(m),
            child: Container(
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(children: [
                // Name
                Expanded(flex: 3, child: Row(children: [
                  Icon(Icons.circle,
                      size: 8,
                      color: m.active ? AppColors.ok : AppColors.textMuted),
                  const SizedBox(width: 10),
                  Text(m.name, style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w500)),
                ])),
                // Shift
                Expanded(flex: 2, child: Text(
                    '${m.defaultShiftStart} – ${m.defaultShiftEnd}',
                    style: AppText.mono)),
                // Status
                Expanded(flex: 1, child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: m.active ? AppColors.okBg : AppColors.surface2,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    m.active ? 'ACTIVE' : 'INACTIVE',
                    style: TextStyle(
                      fontSize: 10, fontWeight: FontWeight.w700,
                      color: m.active ? AppColors.ok : AppColors.textMuted,
                      fontFamily: 'JetBrainsMono',
                    ),
                  ),
                )),
                // Actions
                SizedBox(width: 120, child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(icon: const Icon(Icons.edit_outlined, size: 16),
                        onPressed: () => _showDialog(m),
                        tooltip: 'Edit',
                        color: AppColors.textMuted),
                    if (m.active)
                      IconButton(
                          icon: const Icon(Icons.pause_circle_outline, size: 16),
                          onPressed: () => _deactivate(m),
                          tooltip: 'Deactivate',
                          color: AppColors.textMuted),
                    IconButton(
                        icon: const Icon(Icons.delete_forever_outlined, size: 16),
                        onPressed: () => _delete(m),
                        tooltip: 'Delete permanently',
                        color: AppColors.err),
                  ],
                )),
              ]),
            ),
          ),
          const Divider(height: 0),
        ])),
      ]),
    );
  }
}

// ── Machine dialog ────────────────────────────────────────────────────────────
class _MachineDialog extends StatefulWidget {
  final Machine? machine;
  const _MachineDialog({this.machine});

  @override
  State<_MachineDialog> createState() => _MachineDialogState();
}

class _MachineDialogState extends State<_MachineDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _shiftStart;
  late TextEditingController _shiftEnd;
  late TextEditingController _notes;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final m = widget.machine;
    _name       = TextEditingController(text: m?.name ?? '');
    _shiftStart = TextEditingController(text: m?.defaultShiftStart ?? '07:20');
    _shiftEnd   = TextEditingController(text: m?.defaultShiftEnd ?? '22:00');
    _notes      = TextEditingController(text: m?.notes ?? '');
  }

  @override
  void dispose() {
    _name.dispose(); _shiftStart.dispose();
    _shiftEnd.dispose(); _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // Pad times before validation so "9:30" becomes "09:30"
    _padTime(_shiftStart);
    _padTime(_shiftEnd);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (widget.machine == null) {
        await Api.createMachine(
          name: _name.text.trim(),
          shiftStart: _shiftStart.text.trim(),
          shiftEnd: _shiftEnd.text.trim(),
          notes: _notes.text.trim(),
        );
      } else {
        await Api.updateMachine(widget.machine!.id, {
          'name': _name.text.trim(),
          'default_shift_start': _shiftStart.text.trim(),
          'default_shift_end': _shiftEnd.text.trim(),
          'notes': _notes.text.trim(),
        });
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => _saving = false);
      if (mounted) showError(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _dialogHeader(context,
                  widget.machine == null ? 'Add machine' : 'Edit machine'),
              const SizedBox(height: 20),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Machine name *'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: TextFormField(
                  controller: _shiftStart,
                  decoration: const InputDecoration(
                      labelText: 'Default shift start',
                      hintText: '07:20'),
                  validator: _validateTime,
                  onEditingComplete: () => _padTime(_shiftStart),
                )),
                const SizedBox(width: 12),
                Expanded(child: TextFormField(
                  controller: _shiftEnd,
                  decoration: const InputDecoration(
                      labelText: 'Default shift end',
                      hintText: '22:00'),
                  validator: _validateTime,
                  onEditingComplete: () => _padTime(_shiftEnd),
                )),
              ]),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notes,
                decoration: const InputDecoration(labelText: 'Notes'),
                maxLines: 2,
              ),
              const SizedBox(height: 24),
              _dialogActions(context, _saving, _save,
                  widget.machine == null ? 'Add machine' : 'Save changes'),
            ]),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// HOLIDAYS TAB
// ══════════════════════════════════════════════════════════════════════════════

class _HolidaysTab extends StatefulWidget {
  const _HolidaysTab();

  @override
  State<_HolidaysTab> createState() => _HolidaysTabState();
}

class _HolidaysTabState extends State<_HolidaysTab> {
  List<Holiday> _holidays = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      _holidays = await Api.getHolidays();
      setState(() => _loading = false);
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _showDialog([Holiday? holiday]) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _HolidayDialog(holiday: holiday),
    );
    if (result == true) _load();
  }

  Future<void> _delete(Holiday h) async {
    final ok = await showConfirmDialog(context,
        title: 'Remove holiday',
        message: 'Remove "${h.name}" on ${h.holidayDate}?',
        confirmLabel: 'Remove',
        destructive: true);
    if (!ok) return;
    try {
      await Api.deleteHoliday(h.holidayDate);
      if (!mounted) return;
      showSuccess(context, 'Holiday removed');
      _load();
    } catch (e) {
      if (!mounted) return;
      if (mounted) showError(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return _TabScaffold(
      title: 'Holidays',
      count: _holidays.length,
      countLabel: 'configured',
      action: ElevatedButton.icon(
        icon: const Icon(Icons.add, size: 16),
        label: const Text('Add holiday'),
        onPressed: () => _showDialog(),
      ),
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: _holidays.isEmpty,
      emptyWidget: EmptyState(
        icon: Icons.beach_access_outlined,
        message: 'No holidays configured',
        sub: 'Holidays are excluded from planning automatically',
        action: ElevatedButton.icon(
          icon: const Icon(Icons.add, size: 16),
          label: const Text('Add holiday'),
          onPressed: () => _showDialog(),
        ),
      ),
      child: Column(children: [
        _tableHeader(const ['Date', 'Name', 'Type', '']),
        const Divider(height: 0),
        ..._holidays.map((h) => Column(children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Row(children: [
              // Date
              Expanded(flex: 2, child: Text(h.holidayDate, style: AppText.mono)),
              // Name
              Expanded(flex: 3, child: Text(h.name,
                  style: const TextStyle(fontSize: 13))),
              // Type
              Expanded(flex: 1, child: _typeBadge(h.holidayType)),
              // Actions
              SizedBox(width: 80, child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(icon: const Icon(Icons.edit_outlined, size: 16),
                      onPressed: () => _showDialog(h),
                      color: AppColors.textMuted),
                  IconButton(icon: const Icon(Icons.delete_outline, size: 16),
                      onPressed: () => _delete(h),
                      color: AppColors.textMuted),
                ],
              )),
            ]),
          ),
          const Divider(height: 0),
        ])),
      ]),
    );
  }

  Widget _typeBadge(String type) {
    Color bg, fg;
    switch (type) {
      case 'public':
        bg = AppColors.infoBg; fg = AppColors.info; break;
      case 'factory':
        bg = AppColors.warnBg; fg = AppColors.warn; break;
      default:
        bg = AppColors.surface2; fg = AppColors.textMuted;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(type.toUpperCase(),
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
              color: fg, fontFamily: 'JetBrainsMono')),
    );
  }
}

// ── Holiday dialog ────────────────────────────────────────────────────────────
class _HolidayDialog extends StatefulWidget {
  final Holiday? holiday;
  const _HolidayDialog({this.holiday});

  @override
  State<_HolidayDialog> createState() => _HolidayDialogState();
}

class _HolidayDialogState extends State<_HolidayDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _date;
  late TextEditingController _name;
  late TextEditingController _notes;
  String _type = 'public';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final h = widget.holiday;
    _date  = TextEditingController(text: h?.holidayDate ?? '');
    _name  = TextEditingController(text: h?.name ?? '');
    _notes = TextEditingController(text: h?.notes ?? '');
    _type  = h?.holidayType ?? 'public';
  }

  @override
  void dispose() {
    _date.dispose(); _name.dispose(); _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_date.text) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.accent),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      _date.text = picked.toIso8601String().substring(0, 10);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await Api.createHoliday(
        date: _date.text.trim(),
        name: _name.text.trim(),
        type: _type,
        notes: _notes.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => _saving = false);
      if (mounted) showError(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _dialogHeader(context,
                  widget.holiday == null ? 'Add holiday' : 'Edit holiday'),
              const SizedBox(height: 20),

              // Date with picker
              TextFormField(
                controller: _date,
                readOnly: true,
                onTap: _pickDate,
                decoration: InputDecoration(
                  labelText: 'Date *',
                  hintText: 'YYYY-MM-DD',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.calendar_today, size: 16),
                    onPressed: _pickDate,
                  ),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Holiday name *'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 14),

              DropdownButtonFormField<String>(
                value: _type,
                decoration: const InputDecoration(labelText: 'Type'),
                items: const [
                  DropdownMenuItem(value: 'public',  child: Text('Public holiday')),
                  DropdownMenuItem(value: 'factory', child: Text('Factory closure')),
                  DropdownMenuItem(value: 'custom',  child: Text('Custom')),
                ],
                onChanged: (v) => setState(() => _type = v ?? 'public'),
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _notes,
                decoration: const InputDecoration(labelText: 'Notes (optional)'),
                maxLines: 2,
              ),
              const SizedBox(height: 24),

              _dialogActions(context, _saving, _save,
                  widget.holiday == null ? 'Add holiday' : 'Save'),
            ]),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// SHIFT OVERRIDES TAB
// ══════════════════════════════════════════════════════════════════════════════

class _OverridesTab extends StatefulWidget {
  const _OverridesTab();

  @override
  State<_OverridesTab> createState() => _OverridesTabState();
}

class _OverridesTabState extends State<_OverridesTab> {
  List<ShiftOverride> _overrides = [];
  List<Machine> _machines = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        Api.getOverrides(),
        Api.getMachines(),
      ]);
      setState(() {
        _overrides = results[0] as List<ShiftOverride>;
        _machines  = results[1] as List<Machine>;
        _loading   = false;
      });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _showDialog([ShiftOverride? override]) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _OverrideDialog(
          existingOverride: override, machines: _machines),
    );
    if (result == true) _load();
  }

  Future<void> _delete(ShiftOverride o) async {
    final ok = await showConfirmDialog(context,
        title: 'Remove override',
        message: 'Remove shift override for ${o.machineName} on ${o.overrideDate}?',
        confirmLabel: 'Remove',
        destructive: true);
    if (!ok) return;
    try {
      await Api.deleteOverride(o.machineId, o.overrideDate);
      if (!mounted) return;
      showSuccess(context, 'Override removed');
      _load();
    } catch (e) {
      if (!mounted) return;
      if (mounted) showError(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return _TabScaffold(
      title: 'Shift overrides',
      count: _overrides.length,
      countLabel: 'configured',
      action: ElevatedButton.icon(
        icon: const Icon(Icons.add, size: 16),
        label: const Text('Add override'),
        onPressed: _machines.isEmpty ? null : () => _showDialog(),
      ),
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: _overrides.isEmpty,
      emptyWidget: EmptyState(
        icon: Icons.schedule_outlined,
        message: 'No shift overrides',
        sub: 'Override a machine\'s hours for a specific date,\nor mark it as closed',
        action: ElevatedButton.icon(
          icon: const Icon(Icons.add, size: 16),
          label: const Text('Add override'),
          onPressed: () => _showDialog(),
        ),
      ),
      child: Column(children: [
        _tableHeader(const ['Machine', 'Date', 'Hours', 'Status', '']),
        const Divider(height: 0),
        ..._overrides.map((o) => Column(children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Row(children: [
              // Machine
              Expanded(flex: 2, child: Text(o.machineName,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
              // Date
              Expanded(flex: 2, child: Text(o.overrideDate, style: AppText.mono)),
              // Hours
              Expanded(flex: 2, child: o.closed
                  ? const Text('—', style: TextStyle(color: AppColors.textMuted))
                  : Text('${o.shiftStart ?? '?'} – ${o.shiftEnd ?? '?'}',
                      style: AppText.mono)),
              // Status
              Expanded(flex: 1, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: o.closed ? AppColors.errBg : AppColors.okBg,
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(o.closed ? 'CLOSED' : 'OPEN',
                    style: TextStyle(
                      fontSize: 10, fontWeight: FontWeight.w700,
                      color: o.closed ? AppColors.err : AppColors.ok,
                      fontFamily: 'JetBrainsMono',
                    )),
              )),
              // Actions
              SizedBox(width: 80, child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(icon: const Icon(Icons.edit_outlined, size: 16),
                      onPressed: () => _showDialog(o),
                      color: AppColors.textMuted),
                  IconButton(icon: const Icon(Icons.delete_outline, size: 16),
                      onPressed: () => _delete(o),
                      color: AppColors.textMuted),
                ],
              )),
            ]),
          ),
          const Divider(height: 0),
        ])),
      ]),
    );
  }
}

// ── Override dialog ───────────────────────────────────────────────────────────
class _OverrideDialog extends StatefulWidget {
  final ShiftOverride? existingOverride;
  final List<Machine> machines;
  const _OverrideDialog({this.existingOverride, required this.machines});

  @override
  State<_OverrideDialog> createState() => _OverrideDialogState();
}

class _OverrideDialogState extends State<_OverrideDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _date;
  late TextEditingController _shiftStart;
  late TextEditingController _shiftEnd;
  late TextEditingController _reason;
  int? _machineId;
  bool _closed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final o = widget.existingOverride;
    _date       = TextEditingController(text: o?.overrideDate ?? '');
    _shiftStart = TextEditingController(text: o?.shiftStart ?? '07:20');
    _shiftEnd   = TextEditingController(text: o?.shiftEnd ?? '22:00');
    _reason     = TextEditingController(text: o?.reason ?? '');
    _machineId  = o?.machineId ??
        (widget.machines.isNotEmpty ? widget.machines.first.id : null);
    _closed     = o?.closed ?? false;
  }

  @override
  void dispose() {
    _date.dispose(); _shiftStart.dispose();
    _shiftEnd.dispose(); _reason.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_date.text) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.accent),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      _date.text = picked.toIso8601String().substring(0, 10);
    }
  }

  Future<void> _save() async {
    // Pad times before validation so "9:30" becomes "09:30"
    _padTime(_shiftStart);
    _padTime(_shiftEnd);
    if (!_formKey.currentState!.validate()) return;
    if (_machineId == null) return;
    setState(() => _saving = true);
    try {
      await Api.createOverride(
        machineId:    _machineId!,
        overrideDate: _date.text.trim(),
        shiftStart:   _closed ? null : _shiftStart.text.trim(),
        shiftEnd:     _closed ? null : _shiftEnd.text.trim(),
        closed:       _closed,
        reason:       _reason.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => _saving = false);
      if (mounted) showError(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _dialogHeader(context,
                  widget.existingOverride == null ? 'Add shift override' : 'Edit shift override'),
              const SizedBox(height: 20),

              // Machine
              DropdownButtonFormField<int>(
                value: _machineId,
                decoration: const InputDecoration(labelText: 'Machine *'),
                items: widget.machines.map((m) => DropdownMenuItem(
                  value: m.id,
                  child: Text(m.name),
                )).toList(),
                onChanged: widget.existingOverride == null
                    ? (v) => setState(() => _machineId = v)
                    : null, // can't change machine on edit
                validator: (v) => v == null ? 'Required' : null,
              ),
              const SizedBox(height: 14),

              // Date with picker
              TextFormField(
                controller: _date,
                readOnly: true,
                onTap: _pickDate,
                decoration: InputDecoration(
                  labelText: 'Date *',
                  hintText: 'YYYY-MM-DD',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.calendar_today, size: 16),
                    onPressed: _pickDate,
                  ),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 14),

              // Closed toggle
              Container(
                decoration: BoxDecoration(
                  color: _closed ? AppColors.errBg : AppColors.surface2,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.border),
                ),
                child: SwitchListTile(
                  title: const Text('Machine closed this day',
                      style: TextStyle(fontSize: 13)),
                  subtitle: Text(
                    _closed
                        ? 'No production on this date'
                        : 'Machine operates with custom hours',
                    style: const TextStyle(fontSize: 11),
                  ),
                  value: _closed,
                  activeColor: AppColors.err,
                  onChanged: (v) => setState(() => _closed = v),
                  dense: true,
                ),
              ),
              const SizedBox(height: 14),

              // Shift hours (only when open)
              if (!_closed) ...[
                Row(children: [
                  Expanded(child: TextFormField(
                    controller: _shiftStart,
                    decoration: const InputDecoration(
                        labelText: 'Shift start', hintText: '07:20'),
                    validator: _closed ? null : _validateTime,
                    onEditingComplete: () => _padTime(_shiftStart),
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: TextFormField(
                    controller: _shiftEnd,
                    decoration: const InputDecoration(
                        labelText: 'Shift end', hintText: '22:00'),
                    validator: _closed ? null : _validateTime,
                    onEditingComplete: () => _padTime(_shiftEnd),
                  )),
                ]),
                const SizedBox(height: 14),
              ],

              TextFormField(
                controller: _reason,
                decoration: const InputDecoration(
                    labelText: 'Reason (optional)',
                    hintText: 'Maintenance, staff shortage, etc.'),
              ),
              const SizedBox(height: 24),

              _dialogActions(context, _saving, _save,
                  widget.existingOverride == null ? 'Add override' : 'Save'),
            ]),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// SHARED HELPERS
// ══════════════════════════════════════════════════════════════════════════════

class _TabScaffold extends StatelessWidget {
  final String title;
  final int count;
  final String countLabel;
  final Widget action;
  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final bool empty;
  final Widget emptyWidget;
  final Widget child;

  const _TabScaffold({
    super.key,
    required this.title,
    required this.count,
    required this.countLabel,
    required this.action,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.empty,
    required this.emptyWidget,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      // Toolbar
      Container(
        color: AppColors.surface,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(children: [
          Text('$count $countLabel', style: AppText.monoMuted),
          const Spacer(),
          action,
        ]),
      ),
      const Divider(),
      // Content
      Expanded(child: loading
          ? const AppLoading()
          : error != null
              ? ErrorBanner(error!, onRetry: onRetry)
              : empty
                  ? emptyWidget
                  : SingleChildScrollView(child: child)),
    ]);
  }
}

Widget _tableHeader(List<String> cols) {
  return Container(
    color: AppColors.surface,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
    child: Row(children: [
      ...cols.asMap().entries.map((e) {
        final isLast = e.key == cols.length - 1;
        final w = isLast ? 80.0 : null;
        return w != null
            ? SizedBox(width: w)
            : Expanded(child: Text(e.value, style: AppText.caps));
      }),
    ]),
  );
}

Widget _dialogHeader(BuildContext context, String title) {
  return Row(children: [
    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
    const Spacer(),
    IconButton(icon: const Icon(Icons.close, size: 18),
        onPressed: () => Navigator.pop(context, false)),
  ]);
}

Widget _dialogActions(BuildContext context, bool saving,
    VoidCallback onSave, String saveLabel) {
  return Row(mainAxisAlignment: MainAxisAlignment.end, children: [
    OutlinedButton(
      onPressed: () => Navigator.pop(context, false),
      child: const Text('Cancel'),
    ),
    const SizedBox(width: 10),
    ElevatedButton(
      onPressed: saving ? null : onSave,
      child: saving
          ? const SizedBox(width: 16, height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : Text(saveLabel),
    ),
  ]);
}

void _padTime(TextEditingController c) {
  final parts = c.text.split(':');
  if (parts.length == 2) {
    final h = parts[0].padLeft(2, '0');
    final m = parts[1].padLeft(2, '0');
    c.text = '$h:$m';
  }
}

String? _validateTime(String? v) {
  if (v == null || v.trim().isEmpty) return 'Required';
  final parts = v.trim().split(':');
  if (parts.length != 2) return 'Use HH:MM format';
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
    return 'Invalid time';
  }
  return null;
}