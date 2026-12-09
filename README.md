# Heladera App 🧊

Aplicación Flutter para Android que funciona como checklist de los alimentos de
la heladera y como lista de compras compartida por toda la familia.

La heladera es **una sola** para los tres celulares: los cambios de stock se
sincronizan en tiempo real con Firebase Firestore. No hay usuario ni contraseña;
cada persona elige su perfil (Lorena, Horacio o Ulises) para que la app registre
quién hizo cada cambio.

**Estado:** `flutter analyze` sin observaciones, **42 tests** aprobados y **APK de
release compilado**.

> **Si vas a retomar el proyecto después de formatear la PC**, leé
> [CONTEXTO_PARA_RETOMAR.md](CONTEXTO_PARA_RETOMAR.md). Ahí está el estado
> completo, el checklist de respaldo y los pasos para reinstalar Flutter,
> Firebase y compilar de nuevo.

## APK listo para instalar

- Archivo: `dist\HeladeraApp-1.4.0.apk`
- Tamaño: **52,8 MB**
- Paquete: `com.heladera.heladera_app`
- Versión: `1.4.0+11` (`versionCode 11`)
- Android mínimo: **7.0** (`minSdk 24`)
- Firma: **debug** (válida para instalar por fuera de Play Store)
- SHA-256: `E6C2A4CA3BE2F18EEFB29D120E4A51F2B6F4A8A1EBB684CFBBA79886487847D1`

La sincronización, la compra y las notificaciones nativas están activas con este
APK. El relay ya está desplegado en Vercel y configurado en Firestore. Instalá
este APK en los tres celulares y aceptá el permiso de notificaciones. No hace
falta activar Blaze ni pagar Firebase.


## Funcionalidades

- **Una heladera compartida por 3 celulares** con sincronización en tiempo real.
- **Perfiles familiares sin contraseña**: Lorena, Horacio y Ulises. El perfil se
  elige una vez y se puede cambiar desde la pantalla principal.
- **Lista vertical de tarjetas de ancho completo**, agrupadas por categoría.
- **Emoji personalizado por alimento**: elegí el ícono que se muestra en grande
  en cada tarjeta. La paleta incluye emojis para mayonesa `🫙`, salchichas `🌭`,
  tarta `🥧`, cebolla `🧅`, papa `🥔`, aceite `🫒`, caldo `🥣`, sopa `🍲`,
  sal fina `🧂`, sal gruesa `🪨`, papel de cocina `🧻`, jabón para lavarropa
  `🧺` y shampoo `🧴`, además de los de limpieza.
- **Categorías**: Refrigerados, Congelados, Verduras, Frutas, Carnes, Harinados,
  Bebidas, Almacén, Limpieza y Otros. Los productos viejos de Lácteos se migran
  automáticamente a Refrigerados. Limpieza usa `🧴` por defecto.
- **Filtro por categoría**: elegí una o más categorías (Refrigerados, Congelados,
  Harinados, Limpieza, etc.) y el filtro se aplica a **Todos**, **Faltantes** y
  **En stock**. El aviso superior muestra las categorías activas y, al tocarlo,
  quita el filtro. El filtro se guarda localmente en cada celular.
- **Interruptor Hay / No hay** en cada tarjeta: a la izquierda queda **No hay**
  y a la derecha **Hay**. El cambio se ve al instante y se confirma con
  Firestore en segundo plano. No hay cantidades ni botones `−` / `+`.
- **Confirmación antes de eliminar**: tanto el botón de eliminar como el gesto
  de deslizar piden confirmación. Después se puede deshacer desde el aviso.
- **Cambio directo desde la tarjeta**: podés pasar un producto de Hay a No hay
  (o al revés) sin entrar a editarlo. Si el producto se termina, el aviso
  **Se terminó [producto]** llega a los demás celulares.
- **Toque según la pestaña**: en Todos abre la edición, en Faltantes tilda o
  destilda el producto y en En stock no abre la edición.
- **Pestaña Faltantes con compra asistida**:
  - tildá los productos que compraste tocando la tarjeta, el tilde o el botón
    **Agregar a la compra**;
  - tocá **Comprado** para marcarlos como disponibles.
  - Si otro integrante ya repuso un producto, la app lo omite y avisa.
- **Compatibilidad con datos viejos**: las cantidades anteriores se migran
  solas. Cualquier cantidad mayor a 0 se interpreta como **Hay**, y la app
  sigue escribiendo `quantity` 0/1 para que una versión anterior no se rompa.
- **Notificaciones nativas en la bandeja de Android**: solo cuando un producto
  se termina, los demás celulares reciben **Se terminó [producto]** como
  **Heladera App**. No se envían avisos de compra. Se activan con un relay
  gratuito en Vercel, sin plan Blaze ni tarjeta. Ver
  [relay/README.md](relay/README.md).
- **Fade y pop al pasar a No hay**: en **En stock**, la tarjeta se desvanece
  durante 0,5 s; en cualquier pestaña suena un pop. El botón de volumen de la
  barra superior silencia el pop y la preferencia se guarda en cada celular.
- **Registro de los últimos 7 días**: tocá el logo de la heladera (arriba a la
  izquierda) o el icono de historial para ver quién agregó, repuso, eliminó o
  dejó sin stock cada producto durante los últimos 7 días.
- **Filtros con contadores**: Todos, Faltantes y En stock, respetando el filtro
  de categoría activo.
- **Búsqueda** por nombre o categoría.
- **Persistencia local** de los filtros (pestaña y categorías), del perfil y de
  la preferencia de silenciar el pop con `shared_preferences`; los alimentos
  viven en Firestore.
- **Material 3** con tema claro/oscuro e icono propio.
- **Sin envío por email**: la compra se gestiona dentro de la app.

## Cómo funciona la compra

1. En **Faltantes**, tocá el tilde o el botón **Agregar a la compra** de cada
   producto.
2. La barra inferior muestra cuántos productos llevás.
3. Tocá **Comprado** y confirmá.
4. La app marca **solo los productos tildados** como **Hay** y registra la
   compra en la actividad reciente.
5. Los otros celulares ven el estado actualizado. La compra **no** envía
   notificación: los avisos son solo para productos que se terminan.

La compra se hace con una transacción de Firestore: si otro celular ya repuso un
producto, no se pisa ese estado y se cuenta como omitido.

## Notificaciones nativas sin Blaze

La app envía avisos a la bandeja de notificaciones de Android **únicamente**
cuando un producto pasa a **No hay**. El mensaje es exactamente:

```text
Se terminó [producto]
```

No incluye el nombre de la persona ni menciona el stock. Las compras no envían
notificaciones.

El envío usa FCM y un **relay gratuito en Vercel**. No requiere el plan Blaze ni
método de pago. La app lee `relayUrl` y `relaySecret` desde:

```text
households/heladera-familia-lorena-horacio-ulises/config/notifications
```

Por eso, una vez instalado el APK, podés cambiar la URL o el secreto sin
recompilar.

**Estado actual:** el relay está desplegado en
`https://heladera-app-chi.vercel.app/api/notify` y la configuración ya está
cargada en Firestore. Las reglas también están desplegadas. Solo falta instalar
`dist\HeladeraApp-1.4.0.apk` en los tres celulares y aceptar el permiso de
notificaciones (Android 13+). Después, en un celular marcá un producto como
**No hay**: los otros dos deben recibir **Se terminó [producto]**.

Si necesitás recrear el relay desde cero, seguí
[relay/README.md](relay/README.md). El celular que originó el cambio no recibe su
propia notificación. Si no existe el documento de configuración, la app
sincroniza y compra normalmente, pero no envía avisos. No despliegues a la vez el
relay y las Cloud Functions de `functions/`: se duplicarían las notificaciones.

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

1. Pasá `dist\HeladeraApp-1.4.0.apk` a los tres teléfonos (cable USB, Google
   Drive, Telegram o ADB).
2. Habilitá **Instalar apps desconocidas** si Android lo pide.
3. Abrí la app, elegí el perfil de cada persona y aceptá el permiso de
   notificaciones (Android 13+). El relay ya está configurado, así que los avisos
   deben aparecer en la bandeja de Android.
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

- `test/grocery_controller_test.dart`: alta, duplicados, cambio entre Hay y No
  hay, filtros por pestaña y categoría, migración del filtro viejo de Lácteos,
  persistencia del filtro, compra transaccional, omisión de productos ya
  repuestos, cambios en tiempo real y aviso **solo** cuando un producto se
  termina.
- `test/widget_test.dart`: estado vacío, alta, selector de emoji, lista de ancho
  completo, interruptor Hay/No hay, fade de 0,5 s solo en En stock, sonido pop
  en cualquier pestaña, mute persistente, toque por pestaña, confirmación de
  borrado con deshacer, compra asistida sin aviso de éxito, filtro por categoría
  en las 3 pestañas, aviso para quitar el filtro, perfiles, registro de los
  últimos 7 días desde el logo y pantalla angosta en tema oscuro.
- `test/grocery_item_test.dart`: emoji personalizado, emoji por categoría,
  migración de cantidades viejas a Hay/No hay, compatibilidad de escritura,
  categorías nuevas y los emojis de los productos pedidos.
- `test/notification_service_test.dart`: texto exacto `Se terminó [producto]`.
- `test/profile_service_test.dart`: persistencia del perfil e identificador
  estable del dispositivo.

## Estructura del proyecto

```text
lib/
├── config/app_config.dart              # ID fijo del hogar y relay
├── controllers/grocery_controller.dart # Estado, filtros, compra y perfiles
├── models/
│   ├── activity_event.dart             # Actividad reciente
│   ├── family_profile.dart             # Lorena, Horacio y Ulises
│   ├── food_category.dart              # Categorías con emoji
│   ├── grocery_item.dart               # Alimento + hay/no hay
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
│   ├── notification_dispatcher.dart    # Contrato de avisos
│   ├── notification_service.dart       # FCM, relay y avisos locales
│   ├── profile_service.dart            # Perfil guardado localmente
│   ├── pop_sound_service.dart          # Canal nativo del sonido pop
│   └── storage_service.dart            # Filtros locales
├── theme/                              # Material 3 claro/oscuro
└── widgets/                            # Tarjetas, barra de compra, actividad
functions/                              # Cloud Functions (alternativa con Blaze)
relay/                                  # Relay gratuito para FCM (Vercel)
firestore.rules                         # Reglas de Firestore
firebase.json                           # Configuración de Firebase CLI
FIREBASE_SETUP.md                       # Guía de configuración
CONTEXTO_PARA_RETOMAR.md                # Estado y pasos para retomar el proyecto
relay/README.md                         # Guía del relay de notificaciones
```

## Datos en Firestore

```text
households/{householdId}/items/{itemId}
  name, category, inStock, quantity, emoji,
  updatedAt, updatedBy, updatedByName, updatedByDeviceId

households/{householdId}/activity/{eventId}
  type, actorId, actorName, actorDeviceId, message,
  createdAt, productCount, unitCount

households/{householdId}/devices/{deviceId}
  token, profileId, profileName, platform, updatedAt

households/{householdId}/config/notifications
  relayUrl, relaySecret
```

El relay (o las Cloud Functions, si se usan en su lugar) lee los tokens de
`devices` y envía las notificaciones a todos los celulares del hogar, excepto al
que originó el cambio.

## Seguridad y alcance

- La app usa **Authentication anónima**. El perfil no es una medida de seguridad.
- `firestore.rules` limita el acceso al `householdId` fijo y exige sesión
  iniciada. Si cambiás `HOUSEHOLD_ID` con `--dart-define`, actualizá también las
  reglas.
- `google-services.json` y `.firebaserc` están excluidos de Git.
- La service account del relay vive solo en las variables de Vercel. No se
  incluye en el APK ni en el repositorio.
- `relaySecret` es un secreto compartido del hogar; si se filtra, cambialo en
  Vercel y en Firestore.
- Es una app familiar para instalar por fuera de Play Store. Para publicarla
  necesitarías cuentas reales, reglas por usuario y una política de privacidad.

## Notas

- Las notificaciones nativas se activan con el relay gratuito de Vercel
  ([relay/README.md](relay/README.md)) y **no requieren Blaze**. La
  sincronización y la compra funcionan aunque el relay no esté configurado; solo
  se pierden los avisos.
- Las Cloud Functions de `functions/` quedan como alternativa, pero requieren
  Blaze. No uses relay y Functions a la vez.
- El APK actual es `dist\HeladeraApp-1.4.0.apk`, compilado con la configuración
  real de Firebase.
- Versión actual: `1.4.0+11`.
