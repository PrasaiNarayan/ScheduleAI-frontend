import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      // Tab bar
      Container(
        color: AppColors.surface,
        child: TabBar(
          controller: _tabs,
          labelColor: AppColors.accent,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.accent,
          indicatorWeight: 2,
          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          tabs: const [
            Tab(icon: Icon(Icons.receipt_long_outlined, size: 16), text: 'Order Lines'),
            Tab(icon: Icon(Icons.inventory_2_outlined,  size: 16), text: 'Master Products'),
          ],
        ),
      ),
      Expanded(child: TabBarView(
        controller: _tabs,
        children: const [
          _OrderLinesTab(),
          _MasterProductsTab(),
        ],
      )),
    ]);
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB 1 — ORDER LINES (primary view)
// ══════════════════════════════════════════════════════════════════════════════

class _OrderLinesTab extends StatefulWidget {
  const _OrderLinesTab();
  @override
  State<_OrderLinesTab> createState() => _OrderLinesTabState();
}

class _OrderLinesTabState extends State<_OrderLinesTab>
    with AutomaticKeepAliveClientMixin {
  @override bool get wantKeepAlive => true;

  List<OrderLine>  _lines      = [];
  List<Order>      _orders     = [];
  bool             _loading    = true;
  String?          _error;
  String           _search     = '';
  String?          _filterOrder;    // filter by order_id
  String           _filterStatus = 'open';
  String?          _filterAllergen;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        Api.getOrderLines(status: _filterStatus == 'all' ? null : _filterStatus),
        Api.getOrders(),
      ]);
      setState(() {
        _lines   = results[0] as List<OrderLine>;
        _orders  = results[1] as List<Order>;
        _loading = false;
      });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  List<OrderLine> get _filtered {
    return _lines.where((l) {
      if (_search.isNotEmpty &&
          !l.productName.toLowerCase().contains(_search.toLowerCase()) &&
          !l.orderNumber.toLowerCase().contains(_search.toLowerCase()) &&
          !l.customerName.toLowerCase().contains(_search.toLowerCase())) {
        return false;
      }
      if (_filterOrder != null && l.orderNumber != _filterOrder) return false;
      if (_filterAllergen != null) {
        if (_filterAllergen == 'none' && l.hasAllergen) return false;
        if (_filterAllergen != 'none' && l.allergen != _filterAllergen) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final filtered = _filtered;

    return Column(children: [
      // ── Toolbar ──────────────────────────────────────────────────────────
      Container(
        color: AppColors.surface,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Wrap(
          spacing: 8, runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
          SizedBox(width: 200, child: TextField(
            decoration: InputDecoration(
              hintText: 'Search product, order…',
              prefixIcon: const Icon(Icons.search, size: 16),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
            ),
            style: const TextStyle(fontSize: 13),
            onChanged: (v) => setState(() => _search = v),
          )),
          _FilterDrop<String>(
            label: 'Status',
            value: _filterStatus,
            items: const [
              DropdownMenuItem(value: 'all',       child: Text('All statuses')),
              DropdownMenuItem(value: 'open',      child: Text('Open')),
              DropdownMenuItem(value: 'planned',   child: Text('Planned')),
              DropdownMenuItem(value: 'completed', child: Text('Completed')),
              DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
            ],
            onChanged: (v) { setState(() => _filterStatus = v ?? 'open'); _load(); },
          ),
          _FilterDrop<String?>(
            label: 'Order',
            value: _filterOrder,
            items: [
              const DropdownMenuItem(value: null, child: Text('All orders')),
              ..._orders.map((o) => DropdownMenuItem(
                value: o.orderNumber,
                child: Text('${o.orderNumber} — ${o.customerName}'),
              )),
            ],
            onChanged: (v) => setState(() => _filterOrder = v),
          ),
          _FilterDrop<String?>(
            label: 'Allergen',
            value: _filterAllergen,
            items: const [
              DropdownMenuItem(value: null,   child: Text('All allergens')),
              DropdownMenuItem(value: 'A',    child: Text('A – Nuts')),
              DropdownMenuItem(value: 'B',    child: Text('B – Dairy')),
              DropdownMenuItem(value: 'C',    child: Text('C – Gluten')),
              DropdownMenuItem(value: 'none', child: Text('No allergen')),
            ],
            onChanged: (v) => setState(() => _filterAllergen = v),
          ),
          _SummaryChip(label: '${filtered.length} lines', color: AppColors.info),
          _SummaryChip(
            label: '${filtered.where((l) => l.isOverdue).length} overdue',
            color: AppColors.err,
          ),
          IconButton(icon: const Icon(Icons.refresh, size: 18),
              onPressed: _load, color: AppColors.textMuted),
        ]),
      ),
      const Divider(height: 0),

      // ── Table header ─────────────────────────────────────────────────────
      Container(
        color: AppColors.surface2,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: Row(children: [
          _th('Order', 2), _th('Customer', 2), _th('Product', 3),
          _th('Allergen', 1), _th('Qty', 1), _th('Deadline', 2),
          _th('Priority', 1), _th('Status', 1),
        ]),
      ),
      const Divider(height: 0),

      // ── Rows ─────────────────────────────────────────────────────────────
      Expanded(child: _loading
          ? const AppLoading()
          : _error != null
              ? ErrorBanner(_error!, onRetry: _load)
              : filtered.isEmpty
                  ? const EmptyState(
                      icon: Icons.receipt_long_outlined,
                      message: 'No order lines found')
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 0),
                      itemBuilder: (ctx, i) => _OrderLineRow(line: filtered[i]),
                    )),
    ]);
  }
}

class _OrderLineRow extends StatelessWidget {
  final OrderLine line;
  const _OrderLineRow({required this.line});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: line.isOverdue
          ? const Color(0xFFFEF2F2)
          : AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      child: Row(children: [
        // Order number
        Expanded(flex: 2, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(line.orderNumber, style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600,
                fontFamily: 'JetBrainsMono', color: AppColors.info)),
            Text('#${line.id}', style: AppText.monoMuted),
          ])),

        // Customer
        Expanded(flex: 2, child: Text(line.customerName,
            style: const TextStyle(fontSize: 12, color: AppColors.textDim))),

        // Product
        Expanded(flex: 3, child: Row(children: [
          AllergenPill(line.allergen),
          const SizedBox(width: 8),
          Flexible(child: Text(line.productName,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
        ])),

        // Allergen
        Expanded(flex: 1, child: line.hasAllergen
            ? AllergenPill(line.allergen)
            : const Text('—', style: TextStyle(color: AppColors.textMuted))),

        // Quantity
        Expanded(flex: 1, child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.surface2,
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Text('×${line.quantity}',
                style: const TextStyle(
                    fontFamily: 'JetBrainsMono', fontSize: 12,
                    fontWeight: FontWeight.w600, color: AppColors.textDim)),
          ),
        ])),

        // Deadline
        Expanded(flex: 2, child: line.deadline != null
            ? Row(children: [
                Icon(
                  line.isOverdue
                      ? Icons.warning_amber_rounded
                      : Icons.event_outlined,
                  size: 14,
                  color: line.deadlineColor,
                ),
                const SizedBox(width: 5),
                Text(line.deadline!,
                    style: TextStyle(
                        fontFamily: 'JetBrainsMono', fontSize: 12,
                        color: line.deadlineColor,
                        fontWeight: line.isOverdue
                            ? FontWeight.w700 : FontWeight.w400)),
                if (line.isOverdue) ...[
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                        color: AppColors.errBg,
                        borderRadius: BorderRadius.circular(2)),
                    child: const Text('OVERDUE',
                        style: TextStyle(fontSize: 8, fontWeight: FontWeight.w800,
                            color: AppColors.err)),
                  ),
                ],
              ])
            : const Text('—', style: TextStyle(color: AppColors.textMuted))),

        // Priority
        Expanded(flex: 1, child: _PriorityBadge(line.priority)),

        // Status
        Expanded(flex: 1, child: _StatusBadge(line.status)),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB 2 — MASTER PRODUCTS
// ══════════════════════════════════════════════════════════════════════════════

class _MasterProductsTab extends StatefulWidget {
  const _MasterProductsTab();
  @override
  State<_MasterProductsTab> createState() => _MasterProductsTabState();
}

class _MasterProductsTabState extends State<_MasterProductsTab>
    with AutomaticKeepAliveClientMixin {
  @override bool get wantKeepAlive => true;

  List<Product>  _products  = [];
  bool           _loading   = false;
  String?        _error;
  String         _search    = '';
  String?        _filterAllergen;
  int?           _filterCategory;
  bool           _loaded    = false;

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; });
    try {
      _products = await Api.getProducts(
        activeOnly:   true,
        allergenCode: _filterAllergen,
        categoryId:   _filterCategory,
      );
      setState(() { _loading = false; _loaded = true; });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  List<Product> get _filtered {
    if (_search.isEmpty) return _products;
    return _products.where((p) =>
      p.name.toLowerCase().contains(_search.toLowerCase()) ||
      p.categoryName.toLowerCase().contains(_search.toLowerCase()) ||
      (p.allergenName?.toLowerCase().contains(_search.toLowerCase()) ?? false)
    ).toList();
  }

  Future<void> _showDialog(BuildContext ctx, [Product? product]) async {
    final result = await showDialog<bool>(
      context: ctx, barrierDismissible: false,
      builder: (_) => ProductDialog(product: product),
    );
    if (result == true) _fetch();
  }

  Future<void> _delete(Product p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Deactivate product?'),
        content: Text('${p.name} will be hidden from future planning.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Deactivate')),
        ],
      ),
    );
    if (ok == true) {
      await Api.deleteProduct(p.id);
      showSuccess(context, '${p.name} deactivated');
      _fetch();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final filtered = _filtered;

    return Column(children: [
      // Toolbar
      Container(
        color: AppColors.surface,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          SizedBox(width: 240, child: TextField(
            decoration: InputDecoration(
              hintText: 'Search products…',
              prefixIcon: const Icon(Icons.search, size: 16),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
            ),
            style: const TextStyle(fontSize: 13),
            onChanged: (v) => setState(() => _search = v),
          )),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            icon: const Icon(Icons.search, size: 14),
            label: const Text('Load products'),
            onPressed: _fetch,
          ),
          const Spacer(),
          if (_loaded)
            Text('${filtered.length} products',
                style: AppText.monoMuted),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            icon: const Icon(Icons.add, size: 14),
            label: const Text('Add product'),
            onPressed: () => _showDialog(context),
          ),
        ]),
      ),
      const Divider(height: 0),

      // Header
      Container(
        color: AppColors.surface2,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: Row(children: [
          _th('Product', 3), _th('Category', 2), _th('Allergen', 2),
          _th('Priority', 1), _th('Notes', 2), const SizedBox(width: 80),
        ]),
      ),
      const Divider(height: 0),

      Expanded(child: !_loaded
          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.inventory_2_outlined, size: 48,
                  color: AppColors.border),
              const SizedBox(height: 12),
              const Text('Click "Load products" to view master catalogue',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
            ]))
          : _loading ? const AppLoading()
          : _error != null ? ErrorBanner(_error!, onRetry: _fetch)
          : filtered.isEmpty
              ? const EmptyState(message: 'No products found')
              : ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(height: 0),
                  itemBuilder: (ctx, i) => _ProductRow(
                    product: filtered[i],
                    onEdit:   () => _showDialog(ctx, filtered[i]),
                    onDelete: () => _delete(filtered[i]),
                  ),
                )),
    ]);
  }
}

class _ProductRow extends StatelessWidget {
  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const _ProductRow({required this.product, required this.onEdit,
      required this.onDelete});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onEdit,
    child: Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      child: Row(children: [
        Expanded(flex: 3, child: Text(product.name,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
        Expanded(flex: 2, child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.surface2, borderRadius: BorderRadius.circular(3),
            border: Border.all(color: AppColors.border, width: 0.5)),
          child: Text(product.categoryName,
              style: const TextStyle(fontSize: 11, color: AppColors.textDim)))),
        Expanded(flex: 2, child: product.hasAllergen
            ? Row(children: [
                AllergenPill(product.allergenCode),
                const SizedBox(width: 6),
                Flexible(child: Text(product.allergenName ?? '',
                    style: const TextStyle(fontSize: 11, color: AppColors.textDim),
                    overflow: TextOverflow.ellipsis)),
              ])
            : const Text('—', style: TextStyle(color: AppColors.textMuted))),
        Expanded(flex: 1, child: _PriorityBadge(product.priority)),
        Expanded(flex: 2, child: Text(product.notes ?? '—',
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            overflow: TextOverflow.ellipsis)),
        SizedBox(width: 80, child: Row(
            mainAxisAlignment: MainAxisAlignment.end, children: [
          IconButton(icon: const Icon(Icons.edit_outlined, size: 16),
              onPressed: onEdit, color: AppColors.textMuted),
          IconButton(icon: const Icon(Icons.delete_outline, size: 16),
              onPressed: onDelete, color: AppColors.textMuted),
        ])),
      ]),
    ),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// SHARED WIDGETS
// ══════════════════════════════════════════════════════════════════════════════

Widget _th(String label, int flex) => Expanded(
  flex: flex,
  child: Text(label, style: AppText.caps),
);

class _FilterDrop<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  const _FilterDrop({required this.label, required this.value,
      required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 36,
    child: DropdownButtonHideUnderline(child: DropdownButton<T>(
      value: value,
      items: items,
      onChanged: onChanged,
      isDense: true,
      style: const TextStyle(fontSize: 12, color: AppColors.text,
          fontFamily: 'Inter'),
      borderRadius: BorderRadius.circular(4),
    )),
  );
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final Color color;
  const _SummaryChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(3),
      border: Border.all(color: color.withOpacity(0.3)),
    ),
    child: Text(label, style: TextStyle(
        fontSize: 11, fontWeight: FontWeight.w600, color: color)),
  );
}

class _PriorityBadge extends StatelessWidget {
  final int priority;
  const _PriorityBadge(this.priority);

  Color get _color {
    if (priority >= 7) return AppColors.err;
    if (priority >= 5) return AppColors.warn;
    return AppColors.textMuted;
  }

  String get _label {
    if (priority >= 8) return 'Urgent';
    if (priority >= 6) return 'High';
    if (priority >= 4) return 'Normal';
    return 'Low';
  }

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
            color: _color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(3)),
        child: Text('$priority · $_label',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
                color: _color, fontFamily: 'JetBrainsMono')),
      ),
    ],
  );
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge(this.status);

  Color get _color => switch (status) {
    'open'      => AppColors.info,
    'planned'   => AppColors.info,
    'completed' => AppColors.ok,
    'cancelled' => AppColors.textMuted,
    _           => AppColors.textMuted,
  };

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
        color: _color.withOpacity(0.12), borderRadius: BorderRadius.circular(3)),
    child: Text(status.toUpperCase(),
        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700,
            color: _color, letterSpacing: 0.5)),
  );
}

// ── ProductDialog (unchanged from before) ─────────────────────────────────────
class ProductDialog extends StatefulWidget {
  final Product? product;
  const ProductDialog({super.key, this.product});
  @override
  State<ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<ProductDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _notes;
  int? _categoryId;
  int? _allergenId;
  int _priority = 5;
  String? _position;   // 'first', 'last', or null
  bool _saving = false;
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _allergens  = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name       = TextEditingController(text: p?.name ?? '');
    _notes      = TextEditingController(text: p?.notes ?? '');
    _categoryId = p?.categoryId;
    _allergenId = p?.allergenId;
    _priority   = p?.priority ?? 5;
    _position   = p?.position;
    _loadRefs();
  }

  @override
  void dispose() { _name.dispose(); _notes.dispose(); super.dispose(); }

  Future<void> _loadRefs() async {
    try {
      final cats = await Api.getCategories();
      final als  = await Api.getAllergens();
      setState(() {
        _categories = List<Map<String, dynamic>>.from(cats);
        _allergens  = List<Map<String, dynamic>>.from(als);
        _loading    = false;
        if (_categoryId == null && _categories.isNotEmpty) {
          _categoryId = _categories.first['id'] as int;
        }
      });
    } catch (e) { setState(() => _loading = false); }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) { showError(context, 'Select a category'); return; }
    setState(() => _saving = true);
    try {
      final body = <String, dynamic>{
        'name': _name.text.trim(), 'category_id': _categoryId,
        'allergen_id': _allergenId, 'priority': _priority,
        'notes': _notes.text.trim(), 'position': _position,
      };
      if (widget.product == null) await Api.createProduct(body);
      else await Api.updateProduct(widget.product!.id, body);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => _saving = false);
      if (mounted) showError(context, e.toString());
    }
  }

  String _priorityLabel(int p) {
    if (p >= 8) return 'Urgent'; if (p >= 6) return 'High';
    if (p >= 4) return 'Normal'; return 'Low';
  }

  Color _priorityColor(int p) {
    if (p >= 8) return AppColors.err; if (p >= 6) return AppColors.warn;
    if (p >= 4) return AppColors.ok;  return AppColors.textMuted;
  }

  @override
  Widget build(BuildContext context) => Dialog(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Padding(padding: const EdgeInsets.all(24),
        child: Form(key: _formKey, child: Column(mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Text(widget.product == null ? 'Add product' : 'Edit product',
                  style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              IconButton(icon: const Icon(Icons.close, size: 18),
                  onPressed: () => Navigator.pop(context, false)),
            ]),
            const SizedBox(height: 20),
            if (_loading) const Padding(padding: EdgeInsets.all(32),
                child: CircularProgressIndicator())
            else ...[
              TextFormField(controller: _name,
                  decoration: const InputDecoration(labelText: 'Product name *'),
                  validator: (v) => v==null||v.trim().isEmpty ? 'Required' : null),
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                value: _categoryId,
                decoration: const InputDecoration(labelText: 'Category *'),
                items: _categories.map((c) => DropdownMenuItem<int>(
                  value: c['id'] as int,
                  child: Text(c['name'].toString()),
                )).toList(),
                onChanged: (v) => setState(() => _categoryId = v),
                validator: (v) => v==null ? 'Required' : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int?>(
                value: _allergenId,
                decoration: const InputDecoration(labelText: 'Allergen'),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('— none —')),
                  ..._allergens.map((a) => DropdownMenuItem<int?>(
                    value: a['id'] as int,
                    child: Row(children: [
                      AllergenPill(a['code'].toString(), fontSize: 10),
                      const SizedBox(width: 8),
                      Text(a['name'].toString()),
                    ]),
                  )),
                ],
                onChanged: (v) => setState(() => _allergenId = v),
              ),
              const SizedBox(height: 14),
              // Position
              DropdownButtonFormField<String?>(
                value: _position,
                decoration: const InputDecoration(
                  labelText: 'Scheduling position',
                  helperText: 'First: runs before normal products on same machine. Last: runs after.',
                ),
                items: const [
                  DropdownMenuItem(value: null,    child: Text('Normal (no restriction)')),
                  DropdownMenuItem(value: 'first', child: Text('🔼 First only — must run before normal products')),
                  DropdownMenuItem(value: 'last',  child: Text('🔽 Last only — must run after normal products')),
                ],
                onChanged: (v) => setState(() => _position = v),
              ),
              const SizedBox(height: 14),
              Row(children: [
                const Text('Priority', style: TextStyle(fontSize: 12,
                    color: AppColors.textMuted)),
                const SizedBox(width: 12),
                Text('$_priority', style: const TextStyle(fontSize: 18,
                    fontFamily: 'JetBrainsMono', fontWeight: FontWeight.w600)),
                const SizedBox(width: 6),
                Text(_priorityLabel(_priority), style: TextStyle(
                    fontSize: 11, color: _priorityColor(_priority))),
                Expanded(child: Slider(
                  value: _priority.toDouble(), min: 1, max: 10, divisions: 9,
                  activeColor: _priorityColor(_priority),
                  onChanged: (v) => setState(() => _priority = v.round()))),
              ]),
              const SizedBox(height: 8),
              TextFormField(controller: _notes,
                  decoration: const InputDecoration(labelText: 'Notes (optional)'),
                  maxLines: 2),
              const SizedBox(height: 24),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                OutlinedButton(onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel')),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(width: 16, height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2,
                              color: Colors.white))
                      : Text(widget.product==null ? 'Add product' : 'Save changes'),
                ),
              ]),
            ],
          ])),
      ),
    ),
  );
}