/// Filtros de la pantalla principal.
///
/// El orden de las constantes define el orden en el que se muestran las
/// pestañas: 1ra = En stock, 2da = Faltantes, 3ra = Todos.
enum ItemFilter {
  inStock('En stock'),
  missing('Faltantes'),
  all('Todos');

  const ItemFilter(this.label);

  final String label;

  static ItemFilter fromName(String? name) {
    for (final filter in values) {
      if (filter.name == name) return filter;
    }
    return ItemFilter.all;
  }
}
