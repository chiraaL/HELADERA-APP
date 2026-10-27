/// Filtros de la pantalla principal.
enum ItemFilter {
  all('Todos'),
  missing('Faltantes'),
  inStock('En stock');

  const ItemFilter(this.label);

  final String label;

  static ItemFilter fromName(String? name) {
    for (final filter in values) {
      if (filter.name == name) return filter;
    }
    return ItemFilter.all;
  }
}
