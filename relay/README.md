# Relay gratuito de notificaciones

Este relay permite enviar notificaciones **FCM nativas** a los celulares del
hogar sin activar el plan Blaze de Firebase. Las notificaciones aparecen en la
bandeja de Android como **Heladera App**, no en otra aplicación.

La app ya registra el token FCM de cada celular en
`households/{householdId}/devices`. Cuando un producto se termina, la app llama
a este relay y el relay envía el push a los demás dispositivos. Las compras no
envían notificaciones.

> Las Cloud Functions de `functions/` no hacen falta si usás este relay. No
> despliegues las dos cosas a la vez o los demás celulares recibirán la
> notificación duplicada.

## 1. Crear la service account

1. Entrá a Firebase Console → proyecto `heladera-familia`.
2. **Configuración del proyecto → Cuentas de servicio**.
3. Tocá **Generar nueva clave privada** y descargá el JSON.
4. No subas ese archivo a Git ni lo pongas dentro del APK.

## 2. Crear el proyecto en Vercel

Vercel Hobby es gratuito y no pide tarjeta para este uso familiar.

1. Creá una cuenta en <https://vercel.com/>.
2. Instalá Node.js 20 LTS si no lo tenés:

   ```powershell
   winget install OpenJS.NodeJS.LTS
   ```

   Cerrá y volvé a abrir la terminal.

3. Instalá la CLI de Vercel:

   ```powershell
   npm install -g vercel
   vercel login
   ```

4. Desde la carpeta `relay`:

   ```powershell
   cd relay
   npm install
   vercel
   ```

   Aceptá las opciones por defecto. Cuando pregunte por el directorio del
   proyecto, usá `relay` como raíz.

## 3. Configurar las variables de entorno

Generá un secreto largo, por ejemplo con PowerShell:

```powershell
-join ((48..57) + (65..90) + (97..122) | Get-Random -Count 48 | ForEach-Object { [char]$_ })
```

Convertí el JSON de la service account a base64:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\ruta\serviceAccount.json"))
```

En Vercel, agregá estas variables para Production:

```text
FIREBASE_SERVICE_ACCOUNT = <el base64 del JSON>
RELAY_SECRET             = <el secreto largo>
HOUSEHOLD_ID             = heladera-familia-lorena-horacio-ulises
```

También podés hacerlo desde la CLI:

```powershell
vercel env add FIREBASE_SERVICE_ACCOUNT production
vercel env add RELAY_SECRET production
vercel env add HOUSEHOLD_ID production
```

## 4. Desplegar

```powershell
vercel --prod
```

La URL va a ser parecida a:

```text
https://heladera-relay.vercel.app/api/notify
```

En este proyecto quedó desplegada en:

```text
https://heladera-app-chi.vercel.app/api/notify
```

## 5. Configurar la app desde Firestore

En Firestore, creá el documento:

```text
households/heladera-familia-lorena-horacio-ulises/config/notifications
```

Con estos campos:

```text
relayUrl:    https://heladera-relay.vercel.app/api/notify
relaySecret: <el mismo RELAY_SECRET de Vercel>
```

La app lee esta configuración al iniciar. No hace falta recompilar el APK
cuando cambies la URL o el secreto; alcanza con cerrar y volver a abrir la app.

También podés compilar con valores fijos si preferís no usar Firestore:

```powershell
flutter build apk --release `
  --dart-define=NOTIFY_RELAY_URL=https://heladera-relay.vercel.app/api/notify `
  --dart-define=NOTIFY_RELAY_SECRET=tu-secreto
```

## 6. Probar el relay

Desde PowerShell:

```powershell
$body = @{
  title = "Prueba de Heladera"
  body  = "Si ves esto, el relay funciona."
  data  = @{ type = "test" }
} | ConvertTo-Json

Invoke-RestMethod `
  -Method Post `
  -Uri "https://heladera-relay.vercel.app/api/notify" `
  -Headers @{ "X-Heladera-Secret" = "tu-secreto" } `
  -ContentType "application/json" `
  -Body $body
```

Si no ponés `excludeDeviceId`, el push se manda a todos los dispositivos
registrados. La respuesta debe incluir `ok: true`, `devices`, `sent` y
`failed`.

## 7. Instalar el APK y probar

1. Compilá el APK normalmente:

   ```powershell
   flutter build apk --release
   ```

2. Instalalo en los tres celulares.
3. Abrí la app, elegí el perfil y aceptá las notificaciones.
4. Verificá en Firestore que cada celular tenga su token en
   `households/heladera-familia-lorena-horacio-ulises/devices`.
5. En un celular marcá un producto como **No hay**. Los otros celulares deben
   recibir `Se terminó [producto]` en la bandeja de Android. Las compras no
   notifican.

El celular que originó el cambio no recibe su propia notificación.

## Problemas frecuentes

- **No llegan:** revisá `vercel logs`, que `relayUrl` y `relaySecret` estén
  configurados en Firestore, y que el APK instalado sea el que incluye el
  cliente del relay.
- **401:** el secreto del APK/Firestore no coincide con `RELAY_SECRET`.
- **No hay dispositivos:** abrí la app en cada celular y verificá que los
  documentos de `devices` tengan `token`.
- **Error de FCM:** revisá que la service account sea del proyecto
  `heladera-familia` y que la API de FCM esté habilitada.
- **Notificación duplicada:** no despliegues las Cloud Functions de
  `functions/` si ya estás usando el relay.

## Seguridad

- La service account solo vive en las variables de Vercel; nunca en el APK.
- `RELAY_SECRET` es un secreto compartido del hogar, no una credencial de
  Firebase. Si se filtra, cambialo en Vercel y en Firestore.
- El endpoint no acepta títulos o mensajes arbitrariamente largos.
- Para un uso familiar alcanza; si algún día publicás la app, conviene migrar a
  autenticación real y App Check.
