import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heladera_app/main.dart';
import 'package:heladera_app/models/family_profile.dart';
import 'package:heladera_app/models/food_category.dart';
import 'package:heladera_app/models/grocery_item.dart';
import 'package:heladera_app/repositories/in_memory_grocery_repository.dart';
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
    quantity: 1,
  ),
  GroceryItem(
    id: 'yogur',
    name: 'Yogur',
    category: FoodCategory.refrigerados,
    quantity: 2,
  ),
];

Future<InMemoryGroceryRepository> _pumpApp(
  WidgetTester tester, {
  List<GroceryItem> items = const <GroceryItem>[],
  FamilyProfile? profile = FamilyProfile.lorena,
}) async {
  final repository = InMemoryGroceryRepository(initialItems: items);
  addTearDown(repository.dispose);
  await tester.pumpWidget(
    HeladeraApp(
      repository: repository,
      deviceId: 'device-test',
      initialProfile: profile,
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('muestra el estado vacío y permite agregar un alimento',
      (tester) async {
    await _pumpApp(tester);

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
    expect(find.text('FALTA'), findsOneWidget);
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

    expect(find.text('1 producto · 1 unidad'), findsOneWidget);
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
        quantity: 1,
      ),
      GroceryItem(
        id: 'carne',
        name: 'Carne',
        category: FoodCategory.carnes,
        quantity: 1,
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

  testWidgets('muestra tarjetas de ancho completo y bloquea el + cuando falta',
      (tester) async {
    final repository = await _pumpApp(tester, items: _seed);

    expect(find.text('FALTA'), findsOneWidget);
    expect(find.text('EN STOCK'), findsNWidgets(2));
    expect(find.byType(GridView), findsNothing);
    expect(find.byType(GroceryItemCard), findsNWidgets(3));

    final screenWidth =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    final cardWidth = tester.getSize(find.byType(GroceryItemCard).first).width;
    expect(cardWidth, greaterThan(screenWidth * 0.85));

    final lecheTop = tester.getTopLeft(find.text('Leche')).dy;
    final quesoTop = tester.getTopLeft(find.text('Queso cremoso')).dy;
    final yogurTop = tester.getTopLeft(find.text('Yogur')).dy;
    expect(quesoTop, greaterThan(lecheTop));
    expect(yogurTop, greaterThan(quesoTop));

    await tester.tap(
      find.byTooltip('Para reponerlo, compralo desde Faltantes'),
    );
    await tester.pumpAndSettle();
    expect(find.text('FALTA'), findsOneWidget);
    expect(find.text('Editar alimento'), findsNothing);
    expect(
      repository.items.singleWhere((item) => item.id == 'leche').quantity,
      0,
    );

    await tester.tap(find.byTooltip('Agregar una unidad de Queso cremoso'));
    await tester.pumpAndSettle();
    expect(find.text('FALTA'), findsOneWidget);
    expect(find.text('EN STOCK'), findsNWidgets(2));
    expect(
      repository.items.singleWhere((item) => item.id == 'queso').quantity,
      2,
    );

    await tester.tap(find.byTooltip('Quitar una unidad de Queso cremoso'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Quitar una unidad de Queso cremoso'));
    await tester.pumpAndSettle();

    expect(find.text('FALTA'), findsNWidgets(2));
    expect(find.text('EN STOCK'), findsOneWidget);
    expect(
      repository.items.singleWhere((item) => item.id == 'queso').quantity,
      0,
    );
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

  testWidgets('compra seleccionada y repone solo esa cantidad', (tester) async {
    final repository = await _pumpApp(tester, items: _seed);

    await tester.tap(find.text('Faltantes'));
    await tester.pumpAndSettle();

    expect(find.text('Tildá lo que compraste'), findsOneWidget);

    await tester.tap(find.byTooltip('Seleccionar Leche para comprar').first);
    await tester.pumpAndSettle();
    expect(find.text('1 producto · 1 unidad'), findsOneWidget);

    await tester.tap(find.byTooltip('Comprar una unidad más de Leche'));
    await tester.pumpAndSettle();
    expect(find.text('1 producto · 2 unidades'), findsOneWidget);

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
        repository.items.singleWhere((item) => item.id == 'leche').quantity, 2);
    expect(
        repository.items.singleWhere((item) => item.id == 'queso').quantity, 1);
    expect(
        repository.items.singleWhere((item) => item.id == 'yogur').quantity, 2);
    expect(find.text('Leche'), findsNothing);
    expect(find.text('Tildá lo que compraste'), findsNothing);
    expect(find.text('¡No falta nada!'), findsOneWidget);
    expect(find.textContaining('repuso'), findsNothing);
    expect(find.text('Ver stock'), findsNothing);
  });

  testWidgets('recibe cambios de otro dispositivo', (tester) async {
    final repository = await _pumpApp(tester, items: _seed);
    expect(find.text('FALTA'), findsOneWidget);

    await repository.adjustQuantity(
      'leche',
      1,
      actor: FamilyProfile.horacio,
      deviceId: 'device-horacio',
    );
    await tester.pumpAndSettle();

    expect(find.text('FALTA'), findsNothing);
    expect(find.text('EN STOCK'), findsNWidgets(3));
  });

  testWidgets('permite elegir y cambiar de perfil sin contraseña',
      (tester) async {
    await _pumpApp(tester, profile: null);

    expect(find.textContaining('Quién está usando'), findsOneWidget);
    expect(find.text('Lorena'), findsOneWidget);
    expect(find.text('Horacio'), findsOneWidget);
    expect(find.text('Ulises'), findsOneWidget);

    await tester.tap(find.text('Lorena'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Perfil: Lorena (Mamá)'), findsOneWidget);

    await tester.tap(find.byTooltip('Perfil: Lorena (Mamá)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Horacio'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Perfil: Horacio (Papá)'), findsOneWidget);
  });

  testWidgets('muestra la actividad reciente', (tester) async {
    await _pumpApp(tester, items: _seed);

    await tester.tap(find.byTooltip('Actividad reciente'));
    await tester.pumpAndSettle();

    expect(find.text('Actividad reciente'), findsOneWidget);
    expect(find.text('Todavía no hay actividad.'), findsOneWidget);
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
