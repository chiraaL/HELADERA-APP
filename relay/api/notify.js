import admin from 'firebase-admin';

const CHANNEL_ID = 'heladera_alertas';
const NOTIFICATION_ICON = 'ic_stat_heladera';
const DEFAULT_HOUSEHOLD_ID = 'heladera-familia-lorena-horacio-ulises';

function loadServiceAccount() {
  const raw = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (!raw || !raw.trim()) {
    throw new Error('Falta la variable FIREBASE_SERVICE_ACCOUNT.');
  }

  const json = raw.trim().startsWith('{')
    ? raw
    : Buffer.from(raw, 'base64').toString('utf8');
  const account = JSON.parse(json);
  if (typeof account.private_key === 'string') {
    account.private_key = account.private_key.replace(/\\n/g, '\n');
  }
  return account;
}

if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert(loadServiceAccount()),
  });
}

async function sendToHousehold({
  householdId,
  excludeDeviceId,
  title,
  body,
  data,
}) {
  const db = admin.firestore();
  const devicesSnapshot = await db
    .collection('households')
    .doc(householdId)
    .collection('devices')
    .get();

  const deviceByToken = new Map();
  for (const device of devicesSnapshot.docs) {
    if (excludeDeviceId && device.id === excludeDeviceId) continue;
    const token = device.get('token');
    if (typeof token !== 'string' || token.length < 20) continue;
    deviceByToken.set(token, device.ref);
  }

  const tokens = [...deviceByToken.keys()];
  if (tokens.length === 0) {
    return {devices: 0, sent: 0, failed: 0};
  }

  const payloadData = Object.fromEntries(
    Object.entries({...data, title, body}).map(([key, value]) => [
      key,
      String(value),
    ]),
  );

  let sent = 0;
  let failed = 0;

  for (let start = 0; start < tokens.length; start += 500) {
    const chunk = tokens.slice(start, start + 500);
    const response = await admin.messaging().sendEachForMulticast({
      tokens: chunk,
      notification: {title, body},
      data: payloadData,
      android: {
        priority: 'high',
        notification: {
          channelId: CHANNEL_ID,
          icon: NOTIFICATION_ICON,
          sound: 'default',
        },
      },
    });

    const invalidTokens = [];
    response.responses.forEach((result, index) => {
      if (result.success) {
        sent++;
        return;
      }
      failed++;
      const code = result.error?.code;
      if (
        code === 'messaging/registration-token-not-registered' ||
        code === 'messaging/invalid-registration-token'
      ) {
        invalidTokens.push(chunk[index]);
      } else {
        console.warn('Falló una notificación FCM.', {
          code,
          message: result.error?.message,
        });
      }
    });

    await Promise.all(
      invalidTokens.map(async (token) => {
        const ref = deviceByToken.get(token);
        if (!ref) return;
        try {
          await ref.delete();
        } catch (error) {
          console.warn('No se pudo borrar un token inválido.', {error});
        }
      }),
    );
  }

  return {devices: tokens.length, sent, failed};
}

export default async function handler(req, res) {
  res.setHeader('Cache-Control', 'no-store');

  if (req.method !== 'POST') {
    return res.status(405).json({error: 'Método no permitido.'});
  }

  const secret = process.env.RELAY_SECRET;
  const providedSecret = req.headers['x-heladera-secret'];
  if (
    typeof secret !== 'string' ||
    !secret ||
    typeof providedSecret !== 'string' ||
    providedSecret !== secret
  ) {
    return res.status(401).json({error: 'No autorizado.'});
  }

  const body = req.body;
  if (!body || typeof body !== 'object') {
    return res.status(400).json({error: 'Cuerpo JSON inválido.'});
  }

  const title = typeof body.title === 'string' ? body.title.trim() : '';
  const message = typeof body.body === 'string' ? body.body.trim() : '';
  if (!title || title.length > 120) {
    return res.status(400).json({error: 'Título inválido.'});
  }
  if (!message || message.length > 500) {
    return res.status(400).json({error: 'Mensaje inválido.'});
  }

  const householdId =
    process.env.HOUSEHOLD_ID?.trim() || DEFAULT_HOUSEHOLD_ID;
  const excludeDeviceId =
    typeof body.excludeDeviceId === 'string' && body.excludeDeviceId.trim()
      ? body.excludeDeviceId.trim()
      : undefined;

  const data = {};
  if (body.data && typeof body.data === 'object' && !Array.isArray(body.data)) {
    for (const [key, value] of Object.entries(body.data)) {
      if (value == null) continue;
      data[key.slice(0, 64)] = String(value).slice(0, 500);
    }
  }

  try {
    const result = await sendToHousehold({
      householdId,
      excludeDeviceId,
      title,
      body: message,
      data,
    });
    return res.status(200).json({ok: true, ...result});
  } catch (error) {
    console.error('Error enviando la notificación.', error);
    return res.status(500).json({error: 'No se pudo enviar la notificación.'});
  }
}
