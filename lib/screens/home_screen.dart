import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../controllers/grocery_controller.dart';
import '../models/user_profile.dart';
import '../models/food_category.dart';
import '../models/grocery_item.dart';
import '../models/item_filter.dart';
import '../repositories/grocery_repository.dart';
import '../services/notification_dispatcher.dart';
import '../services/pop_sound_service.dart';
import '../services/storage_service.dart';
import '../widgets/activity_sheet.dart';
import '../widgets/category_filter_bar.dart';
import '../widgets/category_filter_sheet.dart';
import '../widgets/empty_state.dart';
import '../widgets/filter_selector.dart';
import '../widgets/food_form_sheet.dart';
import '../widgets/grocery_item_card.dart';
import '../widgets/purchase_bar.dart';
import 'profile_selection_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.repository,
    this.firestore,
    required this.householdId,
    required this.profile,
    required this.deviceId,
    required this.onChangeProfile,
    this.notifications,
    this.popSound,
    this.onLeaveHousehold,
  });

  final GroceryRepository repository;
  final FirebaseFirestore? firestore;
  final String householdId;
  final UserProfile profile;
  final String deviceId;
  final ValueChanged<UserProfile> onChangeProfile;
  final NotificationDispatcher? notifications;
  final PopSoundPlayer? popSound;
  final VoidCallback? onLeaveHousehold;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final GroceryController _controller;
  late final PopSoundPlayer _popSound;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final Set<String> _purchaseSelection = <String>{};
  final Map<String, GroceryItem> _fadingOutItems = <String, GroceryItem>{};

  bool _isSearching = false;
  bool _isPurchasing = false;
  String _deleteConfirmationText = '';

  @override
  void initState() {
    super.initState();
    _controller = GroceryController(
      repository: widget.repository,
      actor: widget.profile,
      deviceId: widget.deviceId,
      notifications: widget.notifications,
    );
    _popSound = widget.popSound ?? PopSoundService();
    _controller.addListener(_prunePurchaseSelection);
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_prunePurchaseSelection)
      ..dispose();
    unawaited(_popSound.dispose());
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  int get _purchaseProductCount => _purchaseSelection.length;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final showPurchaseBar = _controller.filter == ItemFilter.missing &&
            _controller.countFor(ItemFilter.missing) > 0;

        return Scaffold(
          appBar: _buildAppBar(context),
          floatingActionButton: FloatingActionButton(
            onPressed: _openAddSheet,
            tooltip: 'Agregar alimento',
            child: const Icon(Icons.add_rounded, size: 28),
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                  child: FilterSelector(
                    selected: _controller.filter,
                    counts: <ItemFilter, int>{
                      for (final filter in ItemFilter.values)
                        filter: _controller.countFor(filter),
                    },
                    onSelected: (filter) =>
                        unawaited(_controller.setFilter(filter)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                  child: CategoryFilterBar(
                    selected: _controller.categoryFilter,
                    onOpen: () => unawaited(_openCategoryFilter()),
                    onClear: () => unawaited(_controller.clearCategoryFilter()),
                  ),
                ),
                Expanded(child: _buildContent(context)),
              ],
            ),
          ),
          bottomNavigationBar:
              showPurchaseBar ? _buildPurchaseBar(context) : null,
        );
      },
    );
  }

  // ---------------------------------------------------------------- AppBar

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      titleSpacing: _isSearching ? 4 : 16,
      title: _isSearching ? _buildSearchField(context) : _buildBrand(context),
      actions: _isSearching
          ? [
              IconButton(
                onPressed: _closeSearch,
                tooltip: 'Cerrar búsqueda',
                icon: const Icon(Icons.close_rounded),
              ),
            ]
          : [
              IconButton(
                onPressed: _startSearch,
                tooltip: 'Buscar',
                icon: const Icon(Icons.search_rounded),
              ),
              IconButton(
                onPressed: _showSettings,
                tooltip: 'Configuración',
                icon: const Icon(Icons.settings_rounded, size: 22),
              ),
              IconButton(
                onPressed: _showProfileSwitcher,
                tooltip: 'Perfil: ${widget.profile.name}',
                icon: CircleAvatar(
                  radius: 15,
                  backgroundColor:
                      Theme.of(context).colorScheme.primaryContainer,
                  child: Text(
                    widget.profile.emoji,
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
              ),
            ],
    );
  }

  Widget _buildBrand(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final missing = _controller.countFor(ItemFilter.missing);
    final inStock = _controller.countFor(ItemFilter.inStock);
    final summary = _controller.isLoading
        ? 'Conectando con la heladera…'
        : '${missing == 1 ? '1 faltante' : '$missing faltantes'}'
            ' · ${inStock == 1 ? '1 en stock' : '$inStock en stock'}';

    return Tooltip(
      message: 'Abrir registro de los últimos 7 días',
      child: InkWell(
        onTap: _showActivity,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.kitchen_rounded,
                  color: scheme.onPrimary,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Heladera App',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField(BuildContext context) {
    final theme = Theme.of(context);

    return TextField(
      controller: _searchController,
      focusNode: _searchFocusNode,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onChanged: _controller.setQuery,
      onSubmitted: (_) => _searchFocusNode.unfocus(),
      style: theme.textTheme.bodyLarge,
      decoration: InputDecoration(
        hintText: 'Buscar alimento o categoría',
        border: InputBorder.none,
        isDense: true,
        hintStyle: theme.textTheme.bodyLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  void _startSearch() {
    setState(() => _isSearching = true);
  }

  void _closeSearch() {
    _searchController.clear();
    _controller.setQuery('');
    _searchFocusNode.unfocus();
    setState(() => _isSearching = false);
  }

  Future<void> _openCategoryFilter() async {
    _searchFocusNode.unfocus();
    final selected = await CategoryFilterSheet.show(
      context,
      selected: _controller.categoryFilter,
    );
    if (selected == null || !mounted) return;
    await _controller.setCategoryFilter(selected);
  }

  // ---------------------------------------------------------------- Lista

  Widget _buildContent(BuildContext context) {
    if (_controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final visible = _controller.visibleItems;
    if (visible.isEmpty) return _buildEmptyState(context);
    return _buildGroupedList(context, visible);
  }

  Widget _buildEmptyState(BuildContext context) {
    if (_controller.query.isNotEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: 'Sin resultados',
        message:
            'No encontramos "${_controller.query}". Probá con otro nombre o categoría.',
      );
    }

    if (_controller.totalCount == 0) {
      return EmptyState(
        icon: Icons.kitchen_outlined,
        title: 'Tu heladera está vacía',
        message:
            'Agregá los alimentos que tenés. El stock se comparte entre los 3 celulares.',
        actionLabel: 'Agregar alimento',
        onAction: _openAddSheet,
      );
    }

    if (_controller.hasCategoryFilter) {
      final labels = _controller.categoryFilter
          .map((category) => '${category.emoji} ${category.label}')
          .join(', ');
      return EmptyState(
        icon: Icons.filter_alt_off_rounded,
        title: 'Sin productos con ese filtro',
        message: 'No hay productos de $labels en esta pestaña.',
        actionLabel: 'Quitar filtro',
        actionIcon: Icons.filter_alt_off_rounded,
        onAction: () => unawaited(_controller.clearCategoryFilter()),
      );
    }

    return switch (_controller.filter) {
      ItemFilter.missing => EmptyState(
          icon: Icons.task_alt_rounded,
          title: '¡No falta nada!',
          message:
              'No hay productos marcados como "No hay". Si algo se termina, cambialo a "No hay" para que aparezca acá.',
          actionLabel: 'Ver todos',
          actionIcon: Icons.list_alt_rounded,
          onAction: () => unawaited(_controller.setFilter(ItemFilter.all)),
        ),
      ItemFilter.inStock => EmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'Nada en stock todavía',
          message: 'Marcá como "Hay" los productos que tengas en la heladera.',
          actionLabel: 'Ver todos',
          actionIcon: Icons.list_alt_rounded,
          onAction: () => unawaited(_controller.setFilter(ItemFilter.all)),
        ),
      ItemFilter.all => EmptyState(
          icon: Icons.kitchen_outlined,
          title: 'Tu heladera está vacía',
          message:
              'Agregá los alimentos que tenés. El stock se comparte entre los 3 celulares.',
          actionLabel: 'Agregar alimento',
          onAction: _openAddSheet,
        ),
    };
  }

  Widget _buildGroupedList(
    BuildContext context,
    List<GroceryItem> visibleItems,
  ) {
    final purchaseMode = _controller.filter == ItemFilter.missing;
    final displayItems = List<GroceryItem>.of(visibleItems);
    if (_controller.filter == ItemFilter.inStock) {
      for (final fadingItem in _fadingOutItems.values) {
        if (!displayItems.any((item) => item.id == fadingItem.id)) {
          displayItems.add(fadingItem);
        }
      }
    }

    final groupedItems = <FoodCategory, List<GroceryItem>>{};
    for (final item in displayItems) {
      groupedItems.putIfAbsent(item.category, () => <GroceryItem>[]).add(item);
    }

    final children = <Widget>[];
    for (final category in FoodCategory.values) {
      final categoryItems = groupedItems[category];
      if (categoryItems == null || categoryItems.isEmpty) continue;

      children.add(
        _CategoryHeader(category: category, count: categoryItems.length),
      );
      children.add(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in categoryItems)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildCard(item, purchaseMode),
              ),
          ],
        ),
      );
      children.add(const SizedBox(height: 6));
    }
    children.add(const SizedBox(height: 96));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: children,
    );
  }

  Widget _buildCard(GroceryItem item, bool purchaseMode) {
    final isFading = _controller.filter == ItemFilter.inStock &&
        _fadingOutItems.containsKey(item.id);
    final displayItem = isFading ? _fadingOutItems[item.id]! : item;

    final card = GroceryItemCard(
      item: displayItem,
      purchaseMode: purchaseMode,
      selectedForPurchase: _purchaseSelection.contains(item.id),
      onPurchaseSelected: isFading ? null : () => _togglePurchase(item),
      onStockChanged:
          isFading
              ? (_) {}
              : (inStock) {
                  // En la pestaña Todos no se puede pasar de "No hay" a "Hay".
                  // Eso solo se hace desde Faltantes confirmando la compra.
                  if (_controller.filter == ItemFilter.all && inStock) return;
                  _setStock(item, inStock);
                },
      onTap: isFading
          ? null
          : switch (_controller.filter) {
              ItemFilter.all => () => _openEditSheet(item),
              ItemFilter.missing => () => _togglePurchase(item),
              ItemFilter.inStock => null,
            },
      onDelete: isFading ? () {} : () => _handleDelete(item),
      confirmDelete: isFading ? null : () => _confirmDelete(item),
    );

    if (!isFading) return card;
    return _FadeOutCard(
      key: ValueKey<String>('fade-${item.id}'),
      child: card,
    );
  }

  Widget _buildPurchaseBar(BuildContext context) {
    return PurchaseBar(
      productCount: _purchaseProductCount,
      busy: _isPurchasing,
      onPressed: _confirmPurchase,
    );
  }

  // ------------------------------------------------------------- Compra

  void _prunePurchaseSelection() {
    final missingIds = _controller.items
        .where((item) =>
            !item.inStock && _controller.includesCategory(item.category))
        .map((item) => item.id)
        .toSet();
    _purchaseSelection.removeWhere((id) => !missingIds.contains(id));
  }

  void _togglePurchase(GroceryItem item) {
    setState(() {
      if (!_purchaseSelection.remove(item.id)) {
        _purchaseSelection.add(item.id);
      }
    });
  }

  Future<void> _confirmPurchase() async {
    if (_purchaseSelection.isEmpty || _isPurchasing) return;

    final productCount = _purchaseProductCount;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmar compra'),
        content: Text(
          '${widget.profile.name} va a marcar como disponible $productCount '
          '${productCount == 1 ? 'producto' : 'productos'}.\n\n'
          'La heladera se va a actualizar en los 3 celulares.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Comprado'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isPurchasing = true);
    final selected = Set<String>.from(_purchaseSelection);
    try {
      final result = await _controller.purchaseItems(selected);
      if (!mounted) return;

      setState(() {
        _purchaseSelection.clear();
        _isPurchasing = false;
      });

      if (!result.hasPurchases) {
        _showSnackBar(
          'Esos productos ya estaban en stock. La lista se actualizó.',
        );
        return;
      }

      if (result.skipped > 0) {
        final skippedLabel =
            result.skipped == 1 ? 'producto ya estaba' : 'productos ya estaban';
        _showSnackBar(
          '${result.skipped} $skippedLabel en stock. La lista se actualizó.',
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _isPurchasing = false);
      _showSnackBar(
        'No se pudo confirmar la compra. Revisá la conexión e intentá de nuevo.',
      );
    }
  }

  // ------------------------------------------------------------- Acciones

  Future<void> _setStock(GroceryItem item, bool inStock) async {
    final previousInStock = item.inStock;
    final shouldFadeOut =
        previousInStock && !inStock && _controller.filter == ItemFilter.inStock;

    if (shouldFadeOut && _fadingOutItems.containsKey(item.id)) return;
    if (previousInStock && !inStock) {
      _playPop();
    }

    if (shouldFadeOut) {
      setState(() {
        _fadingOutItems[item.id] = item.copyWith(inStock: false);
      });
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;

      GroceryItem? current;
      for (final candidate in _controller.items) {
        if (candidate.id == item.id) {
          current = candidate;
          break;
        }
      }
      if (current == null || !current.inStock) {
        setState(() => _fadingOutItems.remove(item.id));
        return;
      }

      final pending = _controller.setInStock(item.id, false);
      setState(() => _fadingOutItems.remove(item.id));
      try {
        final changed = await pending;
        if (!mounted || !changed) return;

        _showSnackBar(
          '"${item.name}" ahora no hay.',
          action: SnackBarAction(
            label: 'Ver todos',
            onPressed: () => unawaited(_controller.setFilter(ItemFilter.all)),
          ),
        );
      } catch (error) {
        if (!mounted) return;
        _showSnackBar(
          'No se pudo cambiar el estado. Revisá la conexión.',
        );
      }
      return;
    }

    try {
      await _controller.setInStock(item.id, inStock);
      if (!mounted) return;

      final leavesCurrentFilter = (_controller.filter == ItemFilter.missing &&
              !previousInStock &&
              inStock) ||
          (_controller.filter == ItemFilter.inStock &&
              previousInStock &&
              !inStock);
      if (!leavesCurrentFilter) return;

      _showSnackBar(
        inStock ? '"${item.name}" ahora hay.' : '"${item.name}" ahora no hay.',
        action: SnackBarAction(
          label: 'Ver todos',
          onPressed: () => unawaited(_controller.setFilter(ItemFilter.all)),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      _showSnackBar(
        'No se pudo cambiar el estado. Revisá la conexión.',
      );
    }
  }

  void _playPop() {
    if (_controller.popMuted) return;
    unawaited(_popSound.play());
  }

  Future<void> _openAddSheet() async {
    if (_isSearching) _closeSearch();

    final result = await FoodFormSheet.show(
      context,
      initialInStock: _controller.filter != ItemFilter.missing,
      takenNames:
          _controller.items.map((item) => item.name.toLowerCase()).toSet(),
    );
    if (result == null || !mounted) return;

    try {
      final added = await _controller.addItem(
        name: result.name,
        category: result.category,
        inStock: result.inStock,
        emoji: result.emoji,
      );
      if (!mounted) return;

      if (added == null) {
        _showSnackBar('Ya tenés un alimento con ese nombre en la lista.');
        return;
      }

      final hiddenByFilter =
          (_controller.filter == ItemFilter.missing && added.inStock) ||
              (_controller.filter == ItemFilter.inStock && !added.inStock);

      _showSnackBar(
        '"${added.name}" se agregó a la lista.',
        action: hiddenByFilter
            ? SnackBarAction(
                label: 'Ver todos',
                onPressed: () =>
                    unawaited(_controller.setFilter(ItemFilter.all)),
              )
            : null,
      );
    } catch (error) {
      if (!mounted) return;
      _showSnackBar(
        'No se pudo agregar el alimento. Revisá la conexión.',
      );
    }
  }

  Future<void> _openEditSheet(GroceryItem item) async {
    final result = await FoodFormSheet.show(
      context,
      initialItem: item,
      takenNames: _controller.items
          .where((existing) => existing.id != item.id)
          .map((existing) => existing.name.toLowerCase())
          .toSet(),
    );
    if (result == null || !mounted) return;

    try {
      final updated = await _controller.updateItem(
        item.id,
        name: result.name,
        category: result.category,
        inStock: result.inStock,
        emoji: result.emoji,
      );
      if (!mounted) return;
      if (updated && item.inStock && !result.inStock) {
        _playPop();
      }
      _showSnackBar(
        updated
            ? 'Cambios guardados.'
            : 'Ya tenés otro alimento con ese nombre.',
      );
    } catch (error) {
      if (!mounted) return;
      _showSnackBar(
        'No se pudieron guardar los cambios. Revisá la conexión.',
      );
    }
  }

  Future<bool> _confirmDelete(GroceryItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text('¿Querés eliminar "${item.name}" de la lista?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  void _handleDelete(GroceryItem item) {
    unawaited(_deleteItem(item));
  }

  Future<void> _deleteItem(GroceryItem item) async {
    try {
      final removed = await _controller.removeItem(item.id);
      if (!mounted || removed == null) return;
      _showSnackBar(
        '"${item.name}" eliminado',
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => unawaited(_restoreItem(removed)),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      _showSnackBar(
        'No se pudo eliminar el alimento. Revisá la conexión.',
      );
    }
  }

  Future<void> _restoreItem(GroceryItem item) async {
    try {
      await _controller.restoreItem(item);
    } catch (error) {
      if (!mounted) return;
      _showSnackBar('No se pudo restaurar el alimento.');
    }
  }

  // --------------------------------------------------------- Navegación

  void _showActivity() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ActivitySheet(
        activityStream: _controller.activityStream,
      ),
    );
  }

  void _showProfileSwitcher() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ProfileSwitcherSheet(
        current: widget.profile,
        onSelected: widget.onChangeProfile,
      ),
    );
  }

  void _showFamilyCode() {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Código de familia'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tu código de familia es:',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            SelectableText(
              widget.householdId,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Compartí este código con tu familia para que se unan a la misma heladera.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  /// Hoja de configuración rápida: silenciar pop y ver código de familia.
  void _showSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: StatefulBuilder(
            builder: (context, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Configuración',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 18),
                ListTile(
                  leading: Icon(
                    _controller.popMuted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                  ),
                  title: Text(
                    _controller.popMuted ? 'Activar pop' : 'Silenciar pop',
                  ),
                  trailing: Switch.adaptive(
                    value: _controller.popMuted,
                    onChanged: (_) => setState(() {
                      unawaited(
                        _controller.setPopMuted(!_controller.popMuted),
                      );
                    }),
                  ),
                  onTap: () => setState(() {
                    unawaited(
                      _controller.setPopMuted(!_controller.popMuted),
                    );
                  }),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.qr_code_2_rounded),
                  title: const Text('Código de familia'),
                  subtitle: Text(widget.householdId),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _showFamilyCode();
                  },
                ),
                const SizedBox(height: 8),
                const Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.logout_rounded,
                    color: Colors.redAccent,
                  ),
                  title: const Text(
                    'Salir de esta heladera',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                  subtitle: const Text(
                    'Volverá a la pantalla de código de familia.',
                  ),
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: sheetContext,
                      builder: (_) => AlertDialog(
                        title: const Text('Salir de la heladera'),
                        content: const Text(
                          '¿Querés salir de esta heladera? Podrás '
                          'ingresar otro código de familia.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.of(sheetContext).pop(false),
                            child: const Text('Cancelar'),
                          ),
                          FilledButton(
                            onPressed: () =>
                                Navigator.of(sheetContext).pop(true),
                            child: const Text('Salir'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true && !mounted) return;
                    if (confirm == true) {
                      Navigator.of(sheetContext).pop();
                      await StorageService().clearHouseholdId();
                      widget.onLeaveHousehold?.call();
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.delete_forever_rounded,
                    color: Colors.redAccent,
                  ),
                  title: const Text(
                    'Eliminar esta heladera',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                  subtitle: const Text(
                    'Borrará todos los productos y el historial.',
                  ),
                  onTap: () async {
                    final confirm1 = await showDialog<bool>(
                      context: sheetContext,
                      builder: (_) => AlertDialog(
                        title: const Text('Eliminar heladera'),
                        content: const Text(
                          '¿Estás seguro? Esta acción borrará todos los '
                          'productos y el historial de esta heladera. '
                          'No se puede deshacer.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.of(sheetContext).pop(false),
                            child: const Text('Cancelar'),
                          ),
                          FilledButton(
                            onPressed: () =>
                                Navigator.of(sheetContext).pop(true),
                            child: const Text('Eliminar'),
                          ),
                        ],
                      ),
                    );
                    if (confirm1 != true) return;

                    // Segunda confirmación: escribir "ELIMINAR"
                    final confirmText = await showDialog<bool>(
                      context: sheetContext,
                      builder: (_) => AlertDialog(
                        title: const Text('Confirmar eliminación'),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Escribí "ELIMINAR" para confirmar:',
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              autofocus: true,
                              textCapitalization:
                                  TextCapitalization.characters,
                              onChanged: (value) {
                                setState(() =>
                                    _deleteConfirmationText = value);
                              },
                            ),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.of(sheetContext).pop(false),
                            child: const Text('Cancelar'),
                          ),
                          FilledButton(
                            onPressed: _deleteConfirmationText == 'ELIMINAR'
                                ? () =>
                                    Navigator.of(sheetContext).pop(true)
                                : null,
                            child: const Text('Eliminar'),
                          ),
                        ],
                      ),
                    );
                    if (confirmText != true) return;

                    // Borrar datos de Firestore
                    await _deleteHouseholdData();
                    Navigator.of(sheetContext).pop();
                    await StorageService().clearHouseholdId();
                    widget.onLeaveHousehold?.call();
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSnackBar(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  /// Borra todos los datos del hogar actual en Firestore.
  Future<void> _deleteHouseholdData() async {
    if (widget.firestore == null) return;
    final household = widget.firestore!
        .collection('households')
        .doc(widget.householdId);

    // Colecciones a borrar
    final collections = [
      'items',
      'activity',
      'devices',
    ];

    for (final collection in collections) {
      final snapshot = await household.collection(collection).get();
      if (snapshot.docs.isEmpty) continue;

      var batch = widget.firestore!.batch();
      var count = 0;
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
        count++;
        if (count % 450 == 0) {
          await batch.commit();
          batch = widget.firestore!.batch();
        }
      }
      if (count > 0) {
        await batch.commit();
      }
    }

    // Borrar configuración de notificaciones si existe
    final configDoc = household.collection('config').doc('notifications');
    final configSnapshot = await configDoc.get();
    if (configSnapshot.exists) {
      await configDoc.delete();
    }

    // Borrar el documento del hogar
    await household.delete();
  }
}

/// Desvanece una tarjeta durante 500 ms antes de sacarla de la pestaña.
class _FadeOutCard extends StatefulWidget {
  const _FadeOutCard({super.key, required this.child});

  final Widget child;

  @override
  State<_FadeOutCard> createState() => _FadeOutCardState();
}

class _FadeOutCardState extends State<_FadeOutCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: IgnorePointer(child: widget.child),
    );
  }
}

/// Cabecera de grupo por categoría con su contador.
class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({required this.category, required this.count});

  final FoodCategory category;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: 1.1,
      color: scheme.onSurfaceVariant,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
      child: Row(
        children: [
          Text(category.emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 7),
          Text(category.label.toUpperCase(), style: labelStyle),
          const SizedBox(width: 10),
          Expanded(child: Divider(color: scheme.outlineVariant)),
          const SizedBox(width: 10),
          Text('$count', style: labelStyle),
        ],
      ),
    );
  }
}
