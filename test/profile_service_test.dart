import 'package:flutter_test/flutter_test.dart';
import 'package:heladera_app/models/user_profile.dart';
import 'package:heladera_app/services/device_service.dart';
import 'package:heladera_app/services/profile_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('guarda y recupera el perfil elegido sin credenciales', () async {
    final service = ProfileService();
    expect(await service.load(), isNull);

    await service.save(UserProfile.create('Horacio'));
    expect((await service.load())?.name, 'Horacio');

    await service.save(UserProfile.create('Ulises'));
    expect((await service.load())?.name, 'Ulises');
  });

  test('el identificador del dispositivo se mantiene estable', () async {
    final service = DeviceService();
    final first = await service.loadOrCreate();
    final second = await service.loadOrCreate();

    expect(first, isNotEmpty);
    expect(second, first);
  });
}
