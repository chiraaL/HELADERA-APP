/// Contrato para avisar a los demás celulares del hogar.
///
/// La implementación real usa FCM a través de un relay gratuito. En las
/// pruebas se puede inyectar una implementación falsa para verificar cuándo
/// corresponde avisar.
abstract interface class NotificationDispatcher {
  Future<void> notifyOutOfStock({
    required String itemId,
    required String itemName,
  });

  Future<void> notifyPurchase({
    required int products,
    required int units,
  });
}
