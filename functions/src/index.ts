import {onValueWritten} from "firebase-functions/v2/database";
import {onCall, HttpsError} from 'firebase-functions/v2/https';
import {onDocumentCreated} from 'firebase-functions/v2/firestore';
import {initializeApp} from 'firebase-admin/app';
import {getMessaging} from 'firebase-admin/messaging';
import {getFirestore, FieldValue} from 'firebase-admin/firestore';
import {defineSecret} from 'firebase-functions/params';

initializeApp();
const db = getFirestore();
const esewaSecret = defineSecret('ESEWA_SECRET');
const khaltiSecret = defineSecret('KHALTI_SECRET');

// Creates a payment intent record. Actual provider initiation must be implemented
// against the current official merchant API using server-side credentials.
export const createPaymentIntent = onCall(async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in required');
  const {bookingId, provider} = request.data as {bookingId?: string; provider?: string};
  if (!bookingId || !['esewa', 'khalti'].includes(provider || '')) {
    throw new HttpsError('invalid-argument', 'Valid bookingId and provider required');
  }
  const booking = await db.doc(`bookings/${bookingId}`).get();
  if (!booking.exists || booking.data()?.customerId !== request.auth.uid) {
    throw new HttpsError('permission-denied', 'Booking not found or not yours');
  }
  const ref = db.collection('payments').doc();
  await ref.set({bookingId, customerId: request.auth.uid, provider, status: 'initiated',
    currency: 'NPR', createdAt: FieldValue.serverTimestamp()});
  return {paymentId: ref.id, status: 'initiated',
    message: 'Payment provider checkout integration must be configured before live use.'};
});

// Provider callbacks must be authenticated, signature-verified and idempotent.
// Do not mark a payment successful from a client request.
export const confirmProviderPayment = onCall({secrets: [esewaSecret, khaltiSecret]}, async (request) => {
  if (!request.auth || request.auth.token.admin !== true) {
    throw new HttpsError('permission-denied', 'Only trusted server/admin process may confirm payments');
  }
  const {paymentId, providerReference} = request.data as {paymentId?: string; providerReference?: string};
  if (!paymentId || !providerReference) throw new HttpsError('invalid-argument', 'Missing payment details');
  throw new HttpsError('failed-precondition',
    'Implement provider API status lookup and signature verification before enabling confirmation.');
});

export const notifyNewBooking = onDocumentCreated(
  'bookings/{bookingId}',
  async (event) => {
    const booking = event.data?.data();
    if (!booking) return;

    const workerId = booking.workerId;
    if (!workerId) return;

    await db.collection('booking_events').add({
      bookingId: event.params.bookingId,
      workerId,
      event: 'new_booking',
      createdAt: FieldValue.serverTimestamp(),
    });

    const workerDoc = await db.collection('users').doc(workerId).get();
    const token = workerDoc.data()?.fcmToken;

    if (!token) {
      console.log(`No FCM token found for worker: ${workerId}`);
      return;
    }

    await getMessaging().send({
      token,
      notification: {
        title: 'New Booking Received!',
        body: `You have a new booking for ${booking.serviceName || 'your service'}.`,
      },
      data: {
        bookingId: event.params.bookingId,
        workerId: String(workerId),
        type: 'new_booking',
      },
      android: {
        priority: 'high',
        notification: {
          channelId: 'high_importance_channel',
        },
      },
    });

    console.log(`Booking notification sent to worker: ${workerId}`);
  },
);

// Sync Realtime Database presence to Firestore worker profile.
export const syncWorkerPresence = onValueWritten(
  {
    ref: '/status/{uid}',
    instance: 'local-gig-finder-e0408-default-rtdb',
    region: 'asia-southeast1',
  },
  async (event) => {
    const uid = event.params.uid;
    const presence = event.data.after.val();

    const isOnline = presence?.state === 'online';

    const workerRef = db.collection('workers').doc(uid);
    const worker = await workerRef.get();

    if (!worker.exists) {
      console.log(`Worker profile not found: ${uid}`);
      return;
    }

    await workerRef.update({
      isOnline,
      presenceUpdatedAt: FieldValue.serverTimestamp(),
    });

    console.log(`Worker ${uid} presence updated: ${isOnline}`);
  },
);
