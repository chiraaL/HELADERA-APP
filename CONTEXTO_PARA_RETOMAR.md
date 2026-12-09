# Contexto para retomar Heladera App

> **Fecha de este resumen:** 2026-12-09
> **Estado:** aplicación terminada en su versión `1.4.0+11`, con APK compilado,
> `flutter analyze` limpio y **42 tests** aprobados.
>
> Este archivo es la guía para que una persona o una IA pueda retomar el proyecto
> después de formatear la PC. Antes de tocar código, leer también
> [README.md](README.md) y [FIREBASE_SETUP.md](FIREBASE_SETUP.md).

---

## 1. Lo primero: respaldar antes de formatear

El proyecto **no tiene repositorio remoto de Git** (`git remote -v` no devuelve
nada). Si se formatea la PC sin copiar la carpeta, se pierde el historial y el
código. **No alcanza con copiar solo este archivo.**

### 1.1 Copiar toda la carpeta del proyecto

Copiar como mínimo:

```text
C:\Users\ch1r4\Desktop\APP HELADERA
```

a un pendrive, disco externo o servicio en la nube, **incluyendo la carpeta
oculta `.git`**.

Se puede usar `robocopy` para evitar copiar archivos regenerables:

```powershell
$origen  = "C:\Users\ch1r4\Desktop\APP HELADERA"
$destino = "D:\Respaldo\APP HELADERA"

robocopy $origen $destino /E /XD build .dart_tool .gradle node_modules .vercel /XF *.log
```

Los códigos de salida `0` a `7` de `robocopy` son normales. No usar `/MIR` si el
destino ya tiene otros archivos que no se quieren borrar.

### 1.2 Archivos críticos que Git ignora

Estos archivos **no están versionados** y hay que respaldarlos aparte:

| Archivo | Por qué es importante |
|---|---|
| `.git/` | Historial completo. No hay remoto en GitHub. |
| `android/app/google-services.json` | Configuración real de Firebase. Sin este archivo la app compila, pero falla al abrir. |
| `.firebaserc` | Indica el proyecto Firebase `heladera-familia`. Es fácil de recrear, pero conviene conservarlo. |
| `dist\HeladeraApp-1.4.0.apk` | APK listo para instalar. `dist/` está ignorado por Git. |
| `%USERPROFILE%\Downloads\heladera-familia-firebase-adminsdk-*.json` | Service account del relay. Solo hace falta si se va a recrear el relay en Vercel. **No subirla a Git.** |
| `relay\.vercel\` | Vínculo local con el proyecto de Vercel. Opcional si el relay ya está desplegado. |
| `android/key.properties` y `*.jks` | **Actualmente no existen.** Si en el futuro se firma con clave propia, hay que respaldarlos. |

El APK también se puede copiar fuera del proyecto:

```powershell
Copy-Item "C:\Users\ch1r4\Desktop\APP HELADERA\dist\HeladeraApp-1.4.0.apk" `
  "D:\Respaldo\HeladeraApp-1.4.0.apk"
```

### 1.3 Respaldo opcional del historial con Git

Si se quiere un respaldo extra del historial, sin depender de `.git`:

```powershell
Set-Location "C:\Users\ch1r4\Desktop\APP HELADERA"
git bundle create "D:\Respaldo\heladera-app.bundle" --all
```

Para restaurarlo en otra PC:

```powershell
git clone "D:\Respaldo\heladera-app.bundle" "C:\Users\ch1r4\Desktop\APP HELADERA"
```

El bundle conserva commits e historia, pero **no** incluye
`google-services.json`, `.firebaserc`, el APK ni la service account.

---

## 2. Qué es la app

Heladera App es una aplicación **Flutter para Android** que funciona como:

- checklist de alimentos de la heladera;
- lista de compras compartida;
- registro de actividad familiar;
- sistema de avisos cuando un producto se termina.

La heladera es **una sola** para tres celulares: Lorena, Horacio y Ulises. Los
cambios se sincronizan en tiempo real con **Firebase Firestore**. No hay cuentas
ni contraseñas: cada persona elige su perfil y la app usa autenticación anónima
de Firebase.

Alcance actual:

- Android solamente (no hay carpetas `ios/` ni `web/`).
- Uso familiar, instalación directa del APK (fuera de Play Store).
- Sin publicidad, sin compras dentro de la app y sin backend propio.
- La sincronización y la compra funcionan aunque el relay de notificaciones no
  esté configurado.

---

## 3. Estado exacto al dejar el proyecto

| Dato | Valor |
|---|---|
| Versión de la app | `1.4.0+11` (`versionCode 11`) |
| Paquete Android | `com.heladera.heladera_app` |
| Android mínimo | 7.0 (`minSdk 24`) |
| Rama | `main` |
| Último commit funcional | `b098913 feat: fade, sonido pop y registro de 7 dias` |
| Remoto Git | **Ninguno** |
| Tests | **42 aprobados** |
| Analyze | Sin observaciones |
| APK | `dist\HeladeraApp-1.4.0.apk` |
| Tamaño del APK | 55.397.161 bytes (52,8 MB) |
| SHA-256 | `E6C2A4CA3BE2F18EEFB29D120E4A51F2B6F4A8A1EBB684CFBBA79886487847D1` |
| Firma | Debug (no hay `android/key.properties`) |
| Firebase | Proyecto `heladera-familia` |
| Hogar | `heladera-familia-lorena-horacio-ulises` |
| Relay | `https://heladera-app-chi.vercel.app/api/notify` (ya desplegado) |

> El commit que agrega este documento es posterior a `b098913`. Para ver el
> commit exacto actual usar:
>
> ```powershell
> git log -1 --oneline
> ```

---

## 4. Historia de cómo se construyó

El proyecto se armó de forma incremental, con estos hitos principales:

1. **Base compartida**
   `41e8499 feat: heladera compartida con Firebase, perfiles y compras`
   Se creó la app Flutter, la conexión con Firebase, los perfiles familiares,
   el stock y la compra asistida.

2. **Primer APK documentado**
   `645251f docs: documentar APK 1.2.0 y comando de Firebase`
   `59065bc chore: apuntar el instalador al APK 1.2.0`
   Se agregó la guía de instalación y el script para instalar por ADB.

3. **Mejoras de interfaz**
   `2981c55 feat: volver a la lista de tarjetas de ancho completo`
   `c82d434 feat: emoji por alimento y reglas de toque y reposicion`
   Se pasó a tarjetas de ancho completo, se agregó emoji por alimento y se
   definió qué hace el toque según la pestaña.

4. **Respuesta más rápida**
   `796ce52 perf: actualizar cantidad de forma optimista`
   Los cambios de stock se ven al instante y se confirman en Firestore en
   segundo plano.

5. **Categorías y filtros**
   `e85ad29 Agrega categoria Limpieza y filtro por categoria`
   Se agregaron las categorías actuales, el filtro por categoría y su
   persistencia local.

6. **Notificaciones nativas**
   `f2a5eb3 feat: notificaciones nativas con relay gratuito y FCM`
   `e6d6d81 chore: usar Node 24 en el relay de Vercel`
   `6661065 docs: registrar relay desplegado y configuracion de notificaciones`
   Se implementó FCM con un relay gratuito en Vercel, sin plan Blaze.

7. **Ajustes de comportamiento**
   `3e5f86e feat: avisos solo al terminar, nuevas categorias y confirmacion de borrado`
   Los avisos quedaron solo para productos que se terminan; se agregó
   confirmación antes de borrar y se ampliaron las categorías.

8. **Stock binario**
   `6154051 feat: stock binario hay/no hay y nuevos emojis`
   Se eliminaron las cantidades y los botones `−` / `+`. Ahora cada producto
   está **Hay** o **No hay**. Los datos viejos con cantidad se migran solos.

9. **Últimos detalles de experiencia**
   `b098913 feat: fade, sonido pop y registro de 7 dias`
   Se agregó el fade de 0,5 s en **En stock**, el sonido pop nativo, el mute
   persistente y el registro de actividad de los últimos 7 días.

---

## 5. Funcionalidades actuales

### Heladera y stock

- Lista vertical de tarjetas de ancho completo, agrupadas por categoría.
- Interruptor **No hay / Hay** en cada tarjeta.
- El cambio se ve al instante y se confirma en Firestore en segundo plano.
- No hay cantidades ni steppers.
- Toque según la pestaña:
  - **Todos:** abre la edición.
  - **Faltantes:** tilda o destilda para la compra.
  - **En stock:** no abre la edición.
- Confirmación antes de eliminar, con opción de deshacer.
- Búsqueda por nombre o categoría.
- Filtros **Todos / Faltantes / En stock** con contadores.
- Filtro por categoría aplicado a las tres pestañas.

### Categorías

Refrigerados, Congelados, Verduras, Frutas, Carnes, Harinados, Bebidas,
Almacén, Limpieza y Otros.

- Los datos viejos de **Lácteos** se migran a **Refrigerados**.
- **Limpieza** usa `🧴` por defecto.
- Cada alimento puede tener un emoji personalizado.

### Compra asistida

1. En **Faltantes**, tildar los productos comprados.
2. Tocar **Comprado** y confirmar.
3. La app marca solo esos productos como **Hay**.
4. Se registra la compra en la actividad.
5. Si otro celular ya repuso un producto, la transacción lo omite y avisa.

La compra usa una transacción de Firestore para no pisar cambios ajenos.

### Notificaciones

- Se envían **solo** cuando un producto pasa a **No hay**.
- Texto exacto: `Se terminó [producto]`.
- No incluyen el nombre de la persona ni el stock.
- Las compras no notifican.
- El celular que originó el cambio no recibe su propia notificación.
- Usan FCM y el relay de Vercel; no requieren Blaze.
- Si el relay no está configurado, la sincronización y la compra siguen
  funcionando, pero no hay avisos.

### Fade, pop y mute

- En **En stock**, al pasar de **Hay** a **No hay**, la tarjeta se desvanece
  durante 0,5 s.
- En cualquier pestaña, al pasar a **No hay**, suena un pop.
- El pop se reproduce con `SoundPool` nativo de Android, mediante un canal de
  método. No hay dependencia de audio externa.
- El botón de volumen de la barra superior silencia o activa el pop.
- La preferencia de mute se guarda en el celular con `shared_preferences`.

**Limitación conocida:** el fade y el pop se disparan con cambios locales. Si
otro celular deja un producto sin stock, la tarjeta se actualiza sin animación.
No se implementó animación para cambios remotos.

### Registro de los últimos 7 días

- Se abre tocando el **logo de la heladera** o el **icono de historial**.
- Muestra quién agregó, repuso, eliminó o dejó sin stock cada producto.
- La consulta de Firestore filtra `createdAt >= ahora - 7 días`.
- Se muestran como máximo **200 eventos**, ordenados del más nuevo al más viejo.
- Los eventos viejos no se borran de Firestore; simplemente dejan de mostrarse.

### Perfiles y persistencia local

Perfiles: Lorena, Horacio y Ulises. El perfil no autentica: solo identifica
quién está usando ese celular. Se puede cambiar desde la barra superior.

Claves locales de `shared_preferences`:

```text
heladera.items.v1             # compatibilidad con datos locales viejos
heladera.filter.v1            # pestaña Todos/Faltantes/En stock
heladera.category_filter.v1   # categorías seleccionadas
heladera.pop_muted.v1         # silencio del sonido pop
heladera.device.v1            # ID estable de este celular
heladera.profile.v1           # perfil elegido
```

Los alimentos viven en Firestore, no en `shared_preferences`.

---

## 6. Arquitectura del código

```text
lib/
├── config/
│   └── app_config.dart              # householdId y valores del relay
├── controllers/
│   └── grocery_controller.dart      # Estado, filtros, compra, mute y actividad
├── models/
│   ├── activity_event.dart          # Evento del registro
│   ├── family_profile.dart          # Lorena, Horacio y Ulises
│   ├── food_category.dart           # Categorías con emoji
│   ├── grocery_item.dart            # Alimento + Hay/No hay
│   └── item_filter.dart             # Todos / Faltantes / En stock
├── repositories/
│   ├── grocery_repository.dart      # Contrato de datos
│   ├── firestore_grocery_repository.dart
│   └── in_memory_grocery_repository.dart
├── screens/
│   ├── home_screen.dart             # Pantalla principal
│   └── profile_selection_screen.dart
├── services/
│   ├── device_service.dart          # ID estable del celular
│   ├── notification_dispatcher.dart # Contrato de avisos
│   ├── notification_service.dart    # FCM, relay y notificaciones locales
│   ├── pop_sound_service.dart       # Canal nativo del pop
│   ├── profile_service.dart         # Perfil local
│   └── storage_service.dart         # Filtros y mute locales
├── theme/                           # Material 3 claro/oscuro
└── widgets/                         # Tarjetas, compra, actividad, etc.

android/app/src/main/kotlin/com/heladera/heladera_app/MainActivity.kt
  # SoundPool nativo y canal `com.heladera.heladera_app/sound`

android/app/src/main/res/raw/pop.wav
  # Sonido pop (15.920 bytes)

functions/                            # Cloud Functions (alternativa con Blaze)
relay/                                # Relay gratuito de FCM para Vercel
firestore.rules                       # Reglas de Firestore
firebase.json                         # Configuración de Firebase CLI
FIREBASE_SETUP.md                     # Guía de Firebase
relay/README.md                       # Guía del relay
```

Flujo general:

1. `main.dart` inicializa Firebase, crea o reutiliza la sesión anónima, obtiene
   el ID del dispositivo, carga el perfil y arranca `HomeScreen`.
2. `GroceryController` mantiene los alimentos, filtros, búsqueda, selección de
   compra y actividad.
3. `FirestoreGroceryRepository` escucha `items` y `activity` en tiempo real y
   escribe con transacciones o batches.
4. `NotificationService` registra el token FCM en `devices`, escucha mensajes en
   primer plano y llama al relay cuando corresponde.
5. `PopSoundService` llama al canal nativo; `MainActivity.kt` reproduce el
   sonido con `SoundPool`.

---

## 7. Datos en Firestore

El hogar fijo es:

```text
heladera-familia-lorena-horacio-ulises
```

### `households/{householdId}/items/{itemId}`

```text
name                 string
category             string (nombre del enum FoodCategory)
inStock              bool
quantity             0 o 1 (compatibilidad con versiones viejas)
emoji                string
updatedAt            timestamp del servidor
updatedBy            string (id del perfil)
updatedByName        string
updatedByDeviceId    string
```

### `households/{householdId}/activity/{eventId}`

```text
type                 added | outOfStock | purchase | deleted | restored
actorId              string
actorName            string
actorDeviceId        string
message              string
createdAt            timestamp del servidor
productCount         number
```

La consulta del registro usa:

```dart
.where('createdAt', isGreaterThanOrEqualTo: cutoff)
.orderBy('createdAt', descending: true)
.limit(200)
```

### `households/{householdId}/devices/{deviceId}`

```text
token                string (token FCM)
profileId            string?
profileName          string?
platform             "android"
updatedAt            timestamp del servidor
```

### `households/{householdId}/config/notifications`

```text
relayUrl             string
relaySecret          string (secreto compartido del hogar)
```

> No incluir el valor real de `relaySecret` en documentación, capturas ni Git.
> Si se filtra, cambiarlo en Vercel y en Firestore. La app lo lee al iniciar,
> así que no hace falta recompilar.

### Reglas

`firestore.rules` exige autenticación y limita el acceso al `householdId` fijo.
Si se cambia `HOUSEHOLD_ID` con `--dart-define`, también hay que actualizar el
valor dentro de `firestore.rules` y volver a desplegar.

---

## 8. Firebase y relay

Proyecto: **`heladera-familia`**.

- Authentication: **anónima**.
- Firestore: base creada y reglas desplegadas.
- Cloud Messaging: habilitado.
- Relay: desplegado en Vercel.
- URL: `https://heladera-app-chi.vercel.app/api/notify`.
- El documento `config/notifications` ya tiene `relayUrl` y `relaySecret`.

No hace falta redesplegar el relay para seguir usando la app. Solo hay que
restaurar `google-services.json` y compilar.

### Si se pierde `google-services.json`

1. Entrar a <https://console.firebase.google.com/> con la cuenta de Google del
   proyecto.
2. Proyecto `heladera-familia`.
3. **Configuración del proyecto → Tus apps → Android**.
4. Verificar el paquete `com.heladera.heladera_app`.
5. Descargar `google-services.json`.
6. Copiarlo en `android/app/google-services.json`.

Sin ese archivo, el plugin de Google Services no se aplica y
`Firebase.initializeApp()` falla al abrir la app. El build puede terminar, pero
la app muestra la pantalla **No se pudo conectar**.

### Si se quiere recrear el relay

Seguir [relay/README.md](relay/README.md). Variables de Vercel:

```text
FIREBASE_SERVICE_ACCOUNT = <JSON de la service account en base64>
RELAY_SECRET             = <secreto largo>
HOUSEHOLD_ID             = heladera-familia-lorena-horacio-ulises
```

La service account **no** va al repositorio ni al APK. El secreto real tampoco
se documenta acá.

> No desplegar a la vez el relay y las Cloud Functions de `functions/`: los
> celulares recibirían la notificación duplicada.

---

## 9. Reinstalar el entorno después de formatear

### 9.1 Programas necesarios

- **Git** para Windows.
- **Flutter 3.47.8** (o una versión estable compatible; probado con 3.47.8 /
  Dart 3.13.7).
- **Android Studio** con Android SDK, Platform Tools y un emulador o celular.
- **JDK 21**. El build anterior usó:
  `C:\Users\ch1r4\AppData\Local\Android\jdk21\jdk-21.0.12.1+1`.
  Después de formatear se puede usar el JDK que instala Android Studio.
- **Node.js 20 LTS o superior** solo si se va a tocar el relay o usar Firebase
  CLI. Para compilar la app no hace falta.

### 9.2 Instalar Flutter

Descargar el ZIP oficial de Flutter 3.47.8 para Windows:

```text
https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.47.8-stable.zip
```

Descomprimirlo en una ruta permanente, por ejemplo:

```text
C:\src\flutter
```

Agregar al `PATH`:

```text
C:\src\flutter\bin
```

Verificar:

```powershell
flutter --version
flutter doctor -v
```

> El SDK anterior estaba en una carpeta temporal de OpenCode:
> `C:\Users\ch1r4\AppData\Local\Temp\opencode\flutter_sdk\flutter`.
> Esa ruta **no sobrevive** a un formateo ni debe usarse como instalación
> permanente.

### 9.3 Android SDK y Java

Abrir Android Studio → **More Actions → SDK Manager** e instalar:

- Android SDK Platform (una versión reciente).
- Android SDK Platform-Tools.
- Android SDK Build-Tools.
- Android Emulator (opcional).

Aceptar licencias:

```powershell
flutter doctor --android-licenses
```

Si el build no encuentra Java, apuntar `JAVA_HOME` al JDK 21 o al JBR de Android
Studio. Ejemplo con el JDK que se usó antes:

```powershell
$env:JAVA_HOME = "C:\Users\ch1r4\AppData\Local\Android\jdk21\jdk-21.0.12.1+1"
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
java -version
```

En una instalación nueva de Android Studio, el JBR suele estar en:

```text
C:\Program Files\Android\Android Studio\jbr
```

### 9.4 Restaurar el proyecto

1. Copiar la carpeta respaldada a:
   `C:\Users\ch1r4\Desktop\APP HELADERA`.
2. Confirmar que existen:
   - `.git`
   - `android/app/google-services.json`
   - `.firebaserc`
   - `dist/HeladeraApp-1.4.0.apk` (si se quiere conservar el APK)
3. **Borrar `android/local.properties`** si quedó con la ruta vieja del SDK de
   Flutter. Flutter lo vuelve a generar. También se puede editar a mano, pero es
   más simple borrarlo.
4. Ejecutar:

```powershell
Set-Location "C:\Users\ch1r4\Desktop\APP HELADERA"
flutter pub get
flutter analyze
flutter test
```

Si `flutter pub get` falla por la versión de Dart, revisar que se esté usando
Flutter 3.47.8. El `pubspec.lock` está versionado y fija las dependencias que
funcionaban.

### 9.5 Compilar el APK

```powershell
Set-Location "C:\Users\ch1r4\Desktop\APP HELADERA"
flutter clean
flutter pub get
flutter build apk --release
```

El APK queda en:

```text
build\app\outputs\flutter-apk\app-release.apk
```

Copiarlo a `dist` con el nombre de la versión:

```powershell
Copy-Item `
  "build\app\outputs\flutter-apk\app-release.apk" `
  "dist\HeladeraApp-1.4.0.apk"
```

Verificar el hash:

```powershell
Get-FileHash "dist\HeladeraApp-1.4.0.apk" -Algorithm SHA256
```

### 9.6 Instalar en un celular

Por USB con depuración habilitada:

```powershell
powershell -ExecutionPolicy Bypass -File tool\instalar_apk.ps1 `
  -Apk "dist\HeladeraApp-1.4.0.apk"
```

O manualmente: pasar el APK al celular, habilitar **Instalar apps
desconocidas** y abrirlo.

`tool/instalar_apk.ps1` usa `adb` de:

```text
C:\Users\ch1r4\AppData\Local\Android\Sdk\platform-tools\adb.exe
```

o el `adb` que esté en el `PATH`.

---

## 10. Entorno exacto que se usó antes de formatear

Datos útiles para reproducir el build:

```text
Flutter:       3.47.8
Dart:          3.13.7
JDK:           21
Android SDK:   C:\Users\ch1r4\AppData\Local\Android\Sdk
Gradle:        9.3.1 (wrapper del proyecto)
Java target:   17
Kotlin target: 17
minSdk:        24
applicationId: com.heladera.heladera_app
```

El SDK de Flutter estaba en una carpeta temporal de OpenCode y **ya no es una
instalación permanente**. Después del formateo hay que instalar Flutter de nuevo.

### Advertencias normales de build

Durante el build aparecieron advertencias de Gradle/Kotlin y de SDK XML. No
impidieron generar el APK. Si aparecen de nuevo, no son bloqueantes salvo que el
build termine con error.

### Firma

No existe `android/key.properties` ni un keystore propio. Por eso el APK de
release se firma con las claves de **debug**. Eso es válido para instalar por
fuera de Play Store. Si algún día se publica, hay que crear un keystore y
configurar `android/key.properties`; en ese caso, respaldar el `.jks` y las
contraseñas.

### Scripts de `tool/`

- `tool/instalar_apk.ps1`: instala un APK por ADB. Por defecto apunta a
  `dist\HeladeraApp-1.4.0.apk`; si cambia la versión, pasarle `-Apk` con el
  archivo actual.
- `tool/firebase.ps1`: helper para ejecutar Firebase CLI. Usa la CLI global
  `firebase` si está instalada; si no, cae en la ruta temporal vieja de
  Node/OpenCode. Después de formatear, instalar `firebase-tools` globalmente.
- `tool/generate_icons.ps1`: genera los iconos de la app a partir de
  `assets/icon/`.

---

## 11. Tests y verificación

Comandos:

```powershell
flutter analyze
flutter test
```

Cobertura actual:

- `test/grocery_controller_test.dart`: alta, duplicados, cambio Hay/No hay,
  filtros por pestaña y categoría, migración de Lácteos, persistencia,
  compra transaccional, omisión de productos ya repuestos, cambios en tiempo
  real y aviso solo al terminar.
- `test/widget_test.dart`: estado vacío, alta, selector de emoji, tarjetas de
  ancho completo, interruptor Hay/No hay, fade de 0,5 s solo en En stock, pop en
  cualquier pestaña, mute persistente, toque por pestaña, confirmación de
  borrado con deshacer, compra asistida, filtros, perfiles, registro de 7 días
  y pantalla angosta en tema oscuro.
- `test/grocery_item_test.dart`: emoji personalizado, emoji por categoría,
  migración de cantidades viejas, compatibilidad de escritura, categorías y
  emojis pedidos.
- `test/notification_service_test.dart`: texto exacto `Se terminó [producto]`.
- `test/profile_service_test.dart`: persistencia del perfil e ID estable del
  dispositivo.

Resultado de la última verificación antes del formateo: **42 tests aprobados** y
**analyze limpio**.

---

## 12. Limitaciones y decisiones tomadas

- **Stock binario:** no hay cantidades ni botones `−` / `+`. La decisión fue
  simplificar a **Hay / No hay**.
- **Migración:** cualquier `quantity > 0` vieja se interpreta como **Hay**. La
  app sigue escribiendo `quantity` 0/1 para compatibilidad.
- **Fade y pop locales:** el fade solo se dispara al cambiar desde **En stock**
  en este celular. Los cambios remotos no se animan. El pop también es local.
- **Notificaciones:** solo al terminar un producto; las compras no avisan. El
  dispositivo que originó el cambio queda excluido.
- **Registro:** últimos 7 días, máximo 200 eventos. No hay borrado automático de
  eventos viejos en Firestore.
- **Perfiles:** no son autenticación. Cualquiera puede cambiar el perfil.
- **Seguridad:** autenticación anónima y un `householdId` fijo. Es adecuado para
  uso familiar, no para publicar en Play Store sin cambios.
- **Relay:** ya está desplegado y configurado. No hace falta Blaze. No se deben
  desplegar relay y Cloud Functions a la vez.
- **Firma:** release con debug signing.
- **Sin iOS/web:** el proyecto se pensó solo para Android.

---

## 13. Cómo pedirle a una IA que retome

El usuario puede abrir una sesión nueva y escribir algo como:

```text
Leé CONTEXTO_PARA_RETOMAR.md y README.md del proyecto Heladera App.
Es una app Flutter para Android, versión 1.4.0+11, con Firestore y un relay
FCM en Vercel. Quiero retomar desde el estado documentado.

Antes de cambiar nada:
1. revisá git status y git log -1;
2. confirmá que existan android/app/google-services.json y .firebaserc;
3. ejecutá flutter pub get, flutter analyze y flutter test.

Después contame el estado y esperá mi próxima instrucción.
```

Si se va a compilar, agregar:

```text
Usá Flutter 3.47.8 o compatible. Si android/local.properties tiene una ruta
vieja, borralo antes de compilar. No subas google-services.json, .firebaserc,
la service account ni el relaySecret a Git.
```

Si se va a tocar el relay, recordar:

```text
La service account y el RELAY_SECRET no están en el repo. Están en Vercel.
No los imprimas ni los pegues en la conversación.
```

---

## 14. Checklist final antes de formatear

- [ ] Copiar toda `C:\Users\ch1r4\Desktop\APP HELADERA`, incluida `.git`.
- [ ] Confirmar que `android/app/google-services.json` está en la copia.
- [ ] Confirmar que `.firebaserc` está en la copia.
- [ ] Confirmar que `dist\HeladeraApp-1.4.0.apk` está en la copia.
- [ ] Copiar la service account de `%USERPROFILE%\Downloads\heladera-familia-firebase-adminsdk-*.json` si se va a recrear el relay.
- [ ] Opcional: crear un `git bundle` con todo el historial.
- [ ] Anotar la cuenta de Google/Firebase y la cuenta de Vercel.
- [ ] No incluir secretos en el respaldo público ni en Git.
- [ ] Después de restaurar: borrar `android/local.properties`, ejecutar `flutter pub get`, `flutter analyze` y `flutter test`.
- [ ] Compilar y verificar el hash del APK.

---

## 15. Resumen corto

Heladera App es una app Flutter/Android para una familia, con Firestore en
tiempo real, perfiles sin contraseña, stock Hay/No hay, compra asistida,
notificaciones FCM mediante un relay gratuito en Vercel, fade/pop local, mute
persistente y registro de actividad de 7 días. La versión actual es `1.4.0+11`,
el APK está en `dist\HeladeraApp-1.4.0.apk`, el proyecto no tiene remoto Git y
los archivos de Firebase están fuera de Git. Antes de formatear hay que
respaldar la carpeta completa y esos archivos críticos.
