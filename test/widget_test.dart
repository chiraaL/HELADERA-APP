import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heladera_app/main.dart';
import 'package:heladera_app/models/activity_event.dart';
import 'package:heladera_app/models/user_profile.dart';
import 'package:heladera_app/models/food_category.dart';
import 'package:heladera_app/models/grocery_item.dart';
import 'package:heladera_app/repositories/in_memory_grocery_repository.dart';
import 'package:heladera_app/services/pop_sound_service.dart';
import 'package:heladera_app/widgets/grocery_item_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

const List<GroceryItem> _seed = <GroceryItem>[
  GroceryItem(
    id: 'leche',
    name: 'Leche',
    category: FoodCategory.refrigerados,
  ),
  GroceryItem(
    id: 'queso',
    name: 'Queso cremoso',
    category: FoodCategory.refrigerados,
    inStock: true,
  ),
  GroceryItem(
    id: 'yogur',
    name: 'Yogur',
    category: FoodCategory.refrigerados,
    inStock: true,
  ),
];

Future<InMemoryGroceryRepository> _pumpApp(
  WidgetTester tester, {
  List<GroceryItem> items = const <GroceryItem>[],
  List<ActivityEvent> activity = const <ActivityEvent>[],
  UserProfile? profile,
  PopSoundPlayer? popSound,
  bool forceProfileSelection = false,
}) async {
  final repository = InMemoryGroceryRepository(
    initialItems: items,
    initialActivity: activity,
  );
  addTearDown(repository.dispose);
  await tester.pumpWidget(
    HeladeraApp(
      householdId: 'test-household',
      repository: repository,
      deviceId: 'device-test',
      initialProfile:
          forceProfileSelection ? null : (profile ?? UserProfile.create('Lorena')),
      popSound: popSound ?? _FakePopSound(),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

Finder _switchFor(String tooltip) {
  return find.descendant(
    of: find.byTooltip(tooltip),
    matching: find.byType(Switch),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('muestra el estado vacío y permite agregar un alimento',
      (tester) async {
    final repository = await _pumpApp(tester);

    expect(find.text('Tu heladera está vacía'), findsOneWidget);
    expect(find.text('Todos'), findsOneWidget);
    expect(find.textContaining('email'), findsNothing);

    await tester.tap(find.byTooltip('Agregar alimento'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Leche');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Agregar a la lista'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agregar a la lista'));
    await tester.pumpAndSettle();

    expect(find.text('Leche'), findsOneWidget);
    expect(find.text('HAY'), findsOneWidget);
    expect(repository.items.single.inStock, isTrue);
  });

  testWidgets('permite elegir el emoji que se muestra en la tarjeta',
      (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.byTooltip('Agregar alimento'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Frutillas');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byTooltip('Elegir emoji 🍓'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Elegir emoji 🍓'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Agregar a la lista'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agregar a la lista'));
    await tester.pumpAndSettle();

    expect(find.text('Frutillas'), findsOneWidget);
    expect(find.text('🍓'), findsOneWidget);
  });

  testWidgets('edita solo desde Todos y en Faltantes toca para tildar',
      (tester) async {
    await _pumpApp(tester, items: _seed);

    await tester.tap(find.text('Faltantes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leche'));
    await tester.pumpAndSettle();

    expect(find.text('1 producto'), findsOneWidget);
    expect(find.text('Editar alimento'), findsNothing);

    await tester.tap(find.text('Leche'));
    await tester.pumpAndSettle();
    expect(find.text('Tildá lo que compraste'), findsOneWidget);

    await tester.tap(find.text('Todos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leche'));
    await tester.pumpAndSettle();
    expect(find.text('Editar alimento'), findsOneWidget);

    Navigator.of(tester.element(find.text('Editar alimento'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Editar alimento'), findsNothing);

    await tester.tap(find.text('En stock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Queso cremoso'));
    await tester.pumpAndSettle();
    expect(find.text('Editar alimento'), findsNothing);
  });

  testWidgets(
      'filtra por categoría en las 3 pestañas y el aviso quita el filtro',
      (tester) async {
    const items = <GroceryItem>[
      GroceryItem(
        id: 'leche',
        name: 'Leche',
        category: FoodCategory.refrigerados,
      ),
      GroceryItem(
        id: 'detergente',
        name: 'Detergente',
        category: FoodCategory.limpieza,
        inStock: true,
      ),
      GroceryItem(
        id: 'carne',
        name: 'Carne',
        category: FoodCategory.carnes,
        inStock: true,
      ),
    ];
    await _pumpApp(tester, items: items);

    expect(find.text('Leche'), findsOneWidget);
    expect(find.text('Detergente'), findsOneWidget);
    expect(find.text('Carne'), findsOneWidget);

    await tester.tap(find.text('Filtrar por categoría'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('🧴 Limpieza'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();

    expect(find.text('Detergente'), findsOneWidget);
    expect(find.text('Leche'), findsNothing);
    expect(find.text('Carne'), findsNothing);
    expect(find.textContaining('Filtro:'), findsOneWidget);

    await tester.tap(find.text('Faltantes'));
    await tester.pumpAndSettle();
    expect(find.text('Sin productos con ese filtro'), findsOneWidget);
    expect(find.text('Detergente'), findsNothing);

    await tester.tap(find.text('En stock'));
    await tester.pumpAndSettle();
    expect(find.text('Detergente'), findsOneWidget);
    expect(find.text('Leche'), findsNothing);
    expect(find.text('Carne'), findsNothing);

    await tester.tap(find.textContaining('Filtro:'));
    await tester.pumpAndSettle();
    expect(find.text('Filtrar por categoría'), findsOneWidget);
    expect(find.text('Detergente'), findsOneWidget);
    expect(find.text('Carne'), findsOneWidget);
    expect(find.text('Leche'), findsNothing);

    await tester.tap(find.text('Todos'));
    await tester.pumpAndSettle();
    expect(find.text('Leche'), findsOneWidget);
  });

  testWidgets('el interruptor cambia entre no hay y hay', (tester) async {
    final repository = await _pumpApp(tester, items: _seed);

    // Estado inicial: 1 NO HAY (Leche), 2 HAY (Queso, Yogur)
    expect(find.text('NO HAY'), findsOneWidget);
    expect(find.text('HAY'), findsNWidgets(2));
    expect(find.byType(GroceryItemCard), findsNWidgets(3));

    // En "Todos" se puede pasar de HAY a NO HAY
    await tester.tap(_switchFor('Marcar Queso cremoso como no hay'));
    await tester.pumpAndSettle();
    expect(find.text('NO HAY'), findsNWidgets(2));
    expect(find.text('HAY'), findsOneWidget);
    expect(
      repository.items.singleWhere((item) => item.id == 'queso').inStock,
      isFalse,
    );

    // En "Todos" NO se puede pasar de NO HAY a HAY (solo desde Faltantes)
    await tester.tap(_switchFor('Marcar Leche como hay'));
    await tester.pumpAndSettle();
    expect(find.text('NO HAY'), findsNWidgets(2));
    expect(find.text('HAY'), findsOneWidget);
    expect(
      repository.items.singleWhere((item) => item.id == 'leche').inStock,
      isFalse,
    );
  });

  testWidgets('desvanece al pasar a No hay solo en En stock y hace pop',
      (tester) async {
    final pop = _FakePopSound();
    final repository = await _pumpApp(
      tester,
      items: _seed,
      popSound: pop,
    );

    await tester.tap(find.text('En stock'));
    await tester.pumpAndSettle();
    expect(find.text('Queso cremoso'), findsOneWidget);

    await tester.tap(_switchFor('Marcar Queso cremoso como no hay'));
    await tester.pump();

    expect(pop.playCount, 1);
    final fadeKey = find.byKey(const ValueKey<String>('fade-queso'));
    expect(fadeKey, findsOneWidget);
    expect(find.text('Queso cremoso'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 250));
    final fade = tester.widget<FadeTransition>(
      find.descendant(
        of: fadeKey,
        matching: find.byType(FadeTransition),
      ),
    );
    expect(fade.opacity.value, lessThan(1.0));
    expect(fade.opacity.value, greaterThan(0.0));

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Queso cremoso'), findsNothing);
    expect(find.byKey(const ValueKey<String>('fade-queso')), findsNothing);
    expect(
      repository.items.singleWhere((item) => item.id == 'queso').inStock,
      isFalse,
    );
  });

  testWidgets('hace pop fuera de En stock sin animación de salida',
      (tester) async {
    final pop = _FakePopSound();
    final repository = await _pumpApp(
      tester,
      items: _seed,
      popSound: pop,
    );

    await tester.tap(_switchFor('Marcar Queso cremoso como no hay'));
    await tester.pumpAndSettle();

    expect(pop.playCount, 1);
    expect(find.byKey(const ValueKey<String>('fade-queso')), findsNothing);
    expect(find.text('Queso cremoso'), findsOneWidget);
    expect(
      repository.items.singleWhere((item) => item.id == 'queso').inStock,
      isFalse,
    );
  });

  testWidgets('permite silenciar el pop y recuerda la preferencia',
      (tester) async {
    final pop = _FakePopSound();
    await _pumpApp(tester, items: _seed, popSound: pop);

    // Abrir menú de configuración (tuerca) y silenciar pop
    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Silenciar pop'));
    await tester.pumpAndSettle();
    expect(find.text('Activar pop'), findsOneWidget);

    await tester.tap(_switchFor('Marcar Queso cremoso como no hay'));
    await tester.pumpAndSettle();
    expect(pop.playCount, 0);
  });

  testWidgets('pide confirmación al eliminar y permite deshacer',
      (tester) async {
    await _pumpApp(tester, items: _seed);

    await tester.drag(find.text('Leche'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Eliminar producto'), findsOneWidget);
    expect(find.text('Leche'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Eliminar producto'), findsNothing);
    expect(find.text('Leche'), findsOneWidget);

    await tester.drag(find.text('Leche'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(find.text('Leche'), findsNothing);
    expect(find.text('Deshacer'), findsOneWidget);

    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(find.text('Leche'), findsOneWidget);

    await tester.tap(find.byTooltip('Eliminar Leche'));
    await tester.pumpAndSettle();
    expect(find.text('Eliminar producto'), findsOneWidget);
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(find.text('Leche'), findsNothing);
  });

  testWidgets('compra seleccionada y repone solo los productos tildados',
      (tester) async {
    final repository = await _pumpApp(tester, items: _seed);

    await tester.tap(find.text('Faltantes'));
    await tester.pumpAndSettle();

    expect(find.text('Tildá lo que compraste'), findsOneWidget);

    await tester.tap(find.byTooltip('Seleccionar Leche para comprar').first);
    await tester.pumpAndSettle();
    expect(find.text('1 producto'), findsOneWidget);

    await tester.tap(find.text('Comprado'));
    await tester.pumpAndSettle();

    expect(find.text('Confirmar compra'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Comprado'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      repository.items.singleWhere((item) => item.id == 'leche').inStock,
      isTrue,
    );
    expect(
      repository.items.singleWhere((item) => item.id == 'queso').inStock,
      isTrue,
    );
    expect(
      repository.items.singleWhere((item) => item.id == 'yogur').inStock,
      isTrue,
    );
    expect(find.text('Leche'), findsNothing);
    expect(find.text('Tildá lo que compraste'), findsNothing);
    expect(find.text('¡No falta nada!'), findsOneWidget);
    expect(find.textContaining('repuso'), findsNothing);
    expect(find.text('Ver stock'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('recibe cambios de otro dispositivo', (tester) async {
    final repository = await _pumpApp(tester, items: _seed);
    expect(find.text('NO HAY'), findsOneWidget);

    await repository.setInStock(
      'leche',
      true,
      actor: UserProfile.create('Horacio'),
      deviceId: 'device-horacio',
    );
    await tester.pumpAndSettle();

    expect(find.text('NO HAY'), findsNothing);
    expect(find.text('HAY'), findsNWidgets(3));
  });

  testWidgets('permite elegir y cambiar de perfil sin contraseña',
      (tester) async {
    await _pumpApp(tester, forceProfileSelection: true);

    expect(find.textContaining('identificás en la heladera'), findsOneWidget);

    await tester.tap(find.byType(TextField).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Ana');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Perfil: Ana'), findsOneWidget);

    await tester.tap(find.byTooltip('Perfil: Ana'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Ana Pérez');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Perfil: Ana Pérez'), findsOneWidget);
  });

  testWidgets('muestra el registro de los últimos 7 días', (tester) async {
    await _pumpApp(tester, items: _seed);

    // El registro se abre tocando el logo de la heladera (brand)
    await tester.tap(find.byTooltip('Abrir registro de los últimos 7 días'));
    await tester.pumpAndSettle();

    expect(find.text('Registro de los últimos 7 días'), findsOneWidget);
    expect(
      find.text('Todavía no hay movimientos en los últimos 7 días.'),
      findsOneWidget,
    );
  });

  testWidgets('el logo abre el registro y oculta movimientos viejos',
      (tester) async {
    final recent = ActivityEvent(
      id: 'recent',
      type: ActivityType.added,
      actorId: UserProfile.create('Lorena').id,
      actorName: UserProfile.create('Lorena').name,
      message: 'Lorena agregó Leche.',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    );
    final old = ActivityEvent(
      id: 'old',
      type: ActivityType.added,
      actorId: UserProfile.create('Lorena').id,
      actorName: UserProfile.create('Lorena').name,
      message: 'Lorena agregó Queso.',
      createdAt: DateTime.now().subtract(const Duration(days: 8)),
    );

    await _pumpApp(
      tester,
      items: _seed,
      activity: <ActivityEvent>[recent, old],
    );

    await tester.tap(find.byTooltip('Abrir registro de los últimos 7 días'));
    await tester.pumpAndSettle();

    expect(find.text('Registro de los últimos 7 días'), findsOneWidget);
    expect(find.text(recent.message), findsOneWidget);
    expect(find.text(old.message), findsNothing);
  });

  testWidgets('se renderiza en pantalla angosta y tema oscuro', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearPlatformBrightnessTestValue();
    });

    await _pumpApp(tester, items: _seed);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Faltantes'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Comprado'), findsOneWidget);
  });
}

class _FakePopSound implements PopSoundPlayer {
  int playCount = 0;

  @override
  Future<void> play() async {
    playCount++;
  }

  @override
  Future<void> dispose() async {}
}
