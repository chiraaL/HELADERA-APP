# Heladera App 🧊

Aplicación Flutter para Android que funciona como checklist de los alimentos de
la heladera y como lista de compras compartida por toda la familia.

La heladera es **una sola** para los tres celulares: los cambios de stock se
sincronizan en tiempo real con Firebase Firestore. No hay usuario ni contraseña;
cada persona elige su perfil (Lorena, Horacio o Ulises) para que la app registre
quién hizo cada cambio.

**Estado:** `flutter analyze` sin observaciones, **27 tests** aprobados y **APK de
release compilado**.

## APK listo para instalar

- Archivo: `dist\HeladeraApp-1.2.4.apk`
- Tamaño: **51,5 MB**
- Paquete: `com.heladera.heladera_app`
- Versión: `1.2.4+7` (`versionCode 7`)
- Android mínimo: **7.0** (`minSdk 24`)
- Firma: **debug** (válida para instalar por fuera de Play Store)
- SHA-256: `5144AE1622BA8E2C7E956DC9E65732A2F8C09AC457C27396EB8B0CF7A5E42110`

La sincronización y la compra funcionan con este APK. Las notificaciones push
quedan pendientes de desplegar las Cloud Functions.


## Funcionalidades

- **Una heladera compartida por 3 celulares** con sincronización en tiempo real.
- **Perfiles familiares sin contraseña**: Lorena, Horacio y Ulises. El perfil se
  elige una vez y se puede cambiar desde la pantalla principal.
- **Lista vertical de tarjetas de ancho completo**, agrupadas por categoría.
- **Emoji personalizado por alimento**: elegí el ícono que se muestra en grande
  en cada tarjeta. La paleta incluye emojis de limpieza como `🧴` shampoo o
  detergente, `🧼` jabón, `🧽` esponja, `🪣` balde, `🧹` escoba y `🫧` lavandina.
- **Categoría Limpieza** con `🧴` por defecto, ubicada antes de Otros.
- **Filtro por categoría**: elegí una o más categorías (Lácteos, Limpieza,
  Carnes, etc.) y el filtro se aplica a **Todos**, **Faltantes** y **En stock**.
  El aviso superior muestra las categorías activas y, al tocarlo, quita el
  filtro. El filtro se guarda localmente en cada celular.
- **Control de cantidad `− 0 +`** en cada tarjeta: **0 = falta** y **más de 0 =
  en stock**. El número cambia al instante y la confirmación con Firestore se
  hace en segundo plano.
- **Reposición desde Faltantes**: si un alimento está en 0, el `+` de la
  pestaña Todos queda bloqueado; se repone comprándolo desde Faltantes.
- **Toque según la pestaña**: en Todos abre la edición, en Faltantes tilda o
  destilda el producto y en En stock no abre la edición.
- **Pestaña Faltantes con compra asistida**:
  - tildá los productos que compraste tocando la tarjeta, el tilde o el botón
    **Agregar a la compra**;
  - elegí cuántas unidades reponer de cada uno;
  - tocá **Comprado** para actualizar el stock.
  - Si otro integrante ya repuso un producto, la app lo omite y avisa.
- **Notificaciones push (opcionales)**: el código y las Cloud Functions ya están
  preparados. Para activarlas hay que desplegar las Functions con el plan Blaze.
  Mientras tanto, la app sincroniza y compra sin avisos.
- **Actividad reciente** con quién agregó, repuso, eliminó o dejó sin stock cada
  producto.
- **Filtros con contadores**: Todos, Faltantes y En stock, respetando el filtro
  de categoría activo.
- **Búsqueda** por nombre o categoría.
- **Persistencia local** de los filtros (pestaña y categorías) y del perfil con
  `shared_preferences`; los alimentos viven en Firestore.
- **Material 3** con tema claro/oscuro e icono propio.
- **Sin envío por email**: la compra se gestiona dentro de la app.

## Cómo funciona la compra

1. En **Faltantes**, tocá el tilde o el botón **Agregar a la compra** de cada
   producto.
2. Ajustá las unidades compradas con `−` y `+`.
3. La barra inferior muestra cuántos productos y unidades llevás.
4. Tocá **Comprado** y confirmá.
5. La app repone **solo los productos tildados**, con la cantidad elegida, y
   registra la compra en la actividad reciente.
6. Los otros celulares ven el stock actualizado. Si las Cloud Functions están
   desplegadas, también reciben la notificación de compra.

La compra se hace con una transacción de Firestore: si otro celular ya repuso un
producto, no se pisa ese stock y se cuenta como omitido.

## Perfiles

Los perfiles no autentican: solo identifican a la persona que está usando ese
celular. Cualquier integrante puede cambiar el perfil desde el avatar de la
barra superior. El nombre se guarda junto a cada cambio en Firestore.

## Requisitos

- Flutter **3.47 o superior** (probado con 3.47.8 / Dart 3.13.7).
- Android 7.0 o superior.
- Un proyecto Firebase con Firestore, Authentication anónima y Cloud Messaging.
  Seguí [FIREBASE_SETUP.md](FIREBASE_SETUP.md).

## Puesta en marcha

1. Configurá Firebase una sola vez con [FIREBASE_SETUP.md](FIREBASE_SETUP.md).
   El archivo `android/app/google-services.json` es obligatorio para que la app
   abra.
2. Instalá dependencias:

   ```powershell
   flutter pub get
   ```

3. Ejecutá en un celular o emulador:

   ```powershell
   flutter run
   ```

4. Compilá el APK de release:

   ```powershell
   flutter build apk --release
   ```

   El APK queda en `build/app/outputs/flutter-apk/app-release.apk`.

### Firma para Play Store

Por defecto el release usa las claves de debug, así que compila sin
configuración extra. Para firmar con tu propia clave:

```powershell
cd android/app
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Luego copiá `android/key.properties.example` como `android/key.properties` y
completá las contraseñas. `key.properties` y los `.jks` están excluidos de Git.

```powershell
flutter build appbundle --release
```

## Instalar en los 3 celulares

1. Pasá `dist\HeladeraApp-1.2.4.apk` a los tres teléfonos (cable USB, Google
   Drive, Telegram o ADB).
2. Habilitá **Instalar apps desconocidas** si Android lo pide.
3. Abrí la app, elegí el perfil de cada persona y aceptá el permiso de
   notificaciones (Android 13+). Sin Cloud Functions no se envían push, pero el
   permiso no afecta la sincronización.
4. Verificá que los tres tengan internet la primera vez.

Los tres celulares comparten la misma heladera porque usan el mismo
`householdId` fijo en `lib/config/app_config.dart`:

```text
heladera-familia-lorena-horacio-ulises
```

No hace falta crear una cuenta ni ingresar un código. Cualquier APK compilado con
ese valor comparte los mismos datos.

## Tests

```powershell
flutter analyze
flutter test
```

- `test/grocery_controller_test.dart`: alta, duplicados, cantidades, límites,
  filtros por pestaña y categoría, persistencia del filtro, compra
  transaccional, omisión de productos ya repuestos y cambios en tiempo real.
- `test/widget_test.dart`: estado vacío, alta, selector de emoji, lista de ancho
  completo, toque por pestaña, bloqueo del `+` en faltantes, stepper,
  eliminación con deshacer, compra asistida, filtro por categoría en las 3
  pestañas, aviso para quitar el filtro, perfiles, actividad y pantalla angosta
  en tema oscuro.
- `test/grocery_item_test.dart`: emoji personalizado, emoji por categoría y
  emojis de limpieza.
- `test/profile_service_test.dart`: persistencia del perfil e identificador
  estable del dispositivo.

## Estructura del proyecto

```text
lib/
├── config/app_config.dart              # ID fijo del hogar
├── controllers/grocery_controller.dart # Estado, filtros, compra y perfiles
├── models/
│   ├── activity_event.dart             # Actividad reciente
│   ├── family_profile.dart             # Lorena, Horacio y Ulises
│   ├── food_category.dart              # Categorías con emoji
│   ├── grocery_item.dart               # Alimento + cantidad
│   └── item_filter.dart                # Todos / Faltantes / En stock
├── repositories/
│   ├── grocery_repository.dart         # Contrato de datos
│   ├── firestore_grocery_repository.dart
│   └── in_memory_grocery_repository.dart
├── screens/
│   ├── home_screen.dart                # Heladera, Faltantes y compra
│   └── profile_selection_screen.dart   # Selector y cambio de perfil
├── services/
│   ├── device_service.dart             # ID estable por celular
│   ├── notification_service.dart       # FCM + notificaciones locales
│   ├── profile_service.dart            # Perfil guardado localmente
│   └── storage_service.dart            # Filtros locales
├── theme/                              # Material 3 claro/oscuro
└── widgets/                            # Tarjetas, barra de compra, actividad
functions/                              # Cloud Functions de notificaciones
firestore.rules                         # Reglas de Firestore
firebase.json                           # Configuración de Firebase CLI
FIREBASE_SETUP.md                       # Guía de configuración
```

## Datos en Firestore

```text
households/{householdId}/items/{itemId}
  name, category, quantity,
  updatedAt, updatedBy, updatedByName, updatedByDeviceId

households/{householdId}/activity/{eventId}
  type, actorId, actorName, actorDeviceId, message,
  createdAt, productCount, unitCount

households/{householdId}/devices/{deviceId}
  token, profileId, profileName, platform, updatedAt
```

Las Cloud Functions leen los tokens de `devices` y envían las notificaciones a
todos los celulares del hogar, excepto al que originó el cambio.

## Seguridad y alcance

- La app usa **Authentication anónima**. El perfil no es una medida de seguridad.
- `firestore.rules` limita el acceso al `householdId` fijo y exige sesión
  iniciada. Si cambiás `HOUSEHOLD_ID` con `--dart-define`, actualizá también las
  reglas.
- `google-services.json` y `.firebaserc` están excluidos de Git.
- Es una app familiar para instalar por fuera de Play Store. Para publicarla
  necesitarías cuentas reales, reglas por usuario y una política de privacidad.

## Notas

- Las notificaciones push necesitan desplegar las Cloud Functions y el plan
  **Blaze** de Firebase (tiene cuota gratuita). La sincronización de la heladera
  funciona sin Functions; solo se pierden los avisos.
- El APK actual es `dist\HeladeraApp-1.2.4.apk`, compilado con la configuración
  real de Firebase.
- Versión actual: `1.2.4+7`.
