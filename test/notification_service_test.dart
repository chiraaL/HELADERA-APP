import 'package:flutter_test/flutter_test.dart';
import 'package:heladera_app/services/notification_service.dart';

void main() {
  test('el aviso de falta solo dice que se terminó el producto', () {
    expect(NotificationService.outOfStockMessage('Leche'), 'Se terminó Leche');
    expect(
      NotificationService.outOfStockMessage('Queso cremoso'),
      'Se terminó Queso cremoso',
    );
  });
}
