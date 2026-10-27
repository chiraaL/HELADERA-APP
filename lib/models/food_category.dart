/// Categorías disponibles para clasificar los alimentos de la heladera.
///
/// El orden de las constantes define el orden en el que se agrupan los
/// productos dentro de la heladera y de la lista de faltantes.
enum FoodCategory {
  lacteos('Lácteos', '🥛'),
  verduras('Verduras', '🥬'),
  frutas('Frutas', '🍎'),
  carnes('Carnes', '🥩'),
  bebidas('Bebidas', '🧃'),
  almacen('Almacén', '🥫'),
  otros('Otros', '📦');

  const FoodCategory(this.label, this.emoji);

  final String label;
  final String emoji;

  /// Devuelve la categoría guardada o [FoodCategory.otros] si el valor no
  /// corresponde a ninguna categoría conocida (datos viejos o corruptos).
  static FoodCategory fromName(String? name) {
    for (final category in values) {
      if (category.name == name) return category;
    }
    return FoodCategory.otros;
  }
}
