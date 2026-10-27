/* eslint-disable no-console */
const admin = require('firebase-admin');
const logger = require('firebase-functions/logger');
const {setGlobalOptions} = require('firebase-functions/v2');
const {onDocumentCreated, onDocumentUpdated} = require('firebase-functions/v2/firestore');

admin.initializeApp();

// Cambiá la región si tu proyecto Firebase usa otra. Debe coincidir con la
// región donde desplegás las funciones.
setGlobalOptions({region: 'us-central1', maxInstances: 10});

const CHANNEL_ID = 'heladera_alertas';
const NOTIFICATION_ICON = 'ic_stat_heladera';

/**
 * Envía una notificación a todos los celulares del hogar, salvo al que originó
 * el cambio. También borra los tokens que FCM ya no reconoce.
 */
async function sendToHousehold({
  householdId,
  excludeDeviceId,
  title,
  body,
  data = {},
}) {
  const db = admin.firestore();
  const devicesSnapshot = await db
    .collection('households')
    .doc(householdId)
    .collection('devices')
    .get();

  // token -> referencia al documento del dispositivo
  const deviceByToken = new Map();
  for (const device of devicesSnapshot.docs) {
    if (excludeDeviceId && device.id === excludeDeviceId) continue;
    const token = device.get('token');
    if (typeof token !== 'string' || token.length < 20) continue;
    deviceByToken.set(token, device.ref);
  }

  const tokens = [...deviceByToken.keys()];
  if (tokens.length === 0) {
    logger.info('No hay otros dispositivos para notificar.', {householdId});
    return;
  }

  const payloadData = Object.fromEntries(
    Object.entries({...data, title, body}).map(([key, value]) => [
      key,
      String(value),
    ]),
  );

  for (let start = 0; start < tokens.length; start += 500) {
    const chunk = tokens.slice(start, start + 500);
    let response;

    try {
      response = await admin.messaging().sendEachForMulticast({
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
    } catch (error) {
      logger.error('No se pudo enviar la notificación FCM.', {
        householdId,
        error,
      });
      continue;
    }

    const invalidTokens = [];
    response.responses.forEach((result, index) => {
      if (result.success) return;
      const code = result.error?.code;
      if (
        code === 'messaging/registration-token-not-registered' ||
        code === 'messaging/invalid-registration-token'
      ) {
        invalidTokens.push(chunk[index]);
      } else {
        logger.warn('Falló una notificación FCM.', {
          householdId,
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
          logger.info('Token FCM inválido eliminado.', {device: ref.id});
        } catch (error) {
          logger.warn('No se pudo eliminar el token inválido.', {error});
        }
      }),
    );
  }
}

/**
 * Avisa cuando un producto pasa de tener stock a 0. No se dispara cuando una
 * compra repone el producto (0 -> más de 0).
 */
exports.notifyOutOfStock = onDocumentUpdated(
  'households/{householdId}/items/{itemId}',
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) return;

    const previousQuantity = Number(before.quantity ?? 0);
    const currentQuantity = Number(after.quantity ?? 0);
    if (!(previousQuantity > 0 && currentQuantity === 0)) return;

    const itemName = after.name || 'Producto';
    const actorName = after.updatedByName || 'Alguien';

    try {
      await sendToHousehold({
        householdId: event.params.householdId,
        excludeDeviceId: after.updatedByDeviceId,
        title: `${itemName} se terminó`,
        body: `${actorName} dejó sin stock ${itemName}.`,
        data: {
          type: 'out_of_stock',
          itemId: event.params.itemId,
          itemName,
        },
      });
    } catch (error) {
      logger.error('Error en notifyOutOfStock.', {error});
    }
  },
);

/**
 * Avisa a los demás celulares cuando alguien confirma una compra.
 */
exports.notifyPurchase = onDocumentCreated(
  'households/{householdId}/activity/{eventId}',
  async (event) => {
    const activity = event.data?.data();
    if (!activity || activity.type !== 'purchase') return;

    const actorName = activity.actorName || 'Alguien';
    const message = activity.message || `${actorName} confirmó una compra.`;

    try {
      await sendToHousehold({
        householdId: event.params.householdId,
        excludeDeviceId: activity.actorDeviceId,
        title: 'Compra registrada',
        body: message,
        data: {
          type: 'purchase',
          eventId: event.params.eventId,
          productCount: activity.productCount ?? 0,
          unitCount: activity.unitCount ?? 0,
        },
      });
    } catch (error) {
      logger.error('Error en notifyPurchase.', {error});
    }
  },
);
