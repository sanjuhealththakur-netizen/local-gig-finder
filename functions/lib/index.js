"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.syncWorkerPresence = exports.notifyNewBooking = exports.confirmProviderPayment = exports.createPaymentIntent = void 0;
const database_1 = require("firebase-functions/v2/database");
const https_1 = require("firebase-functions/v2/https");
const firestore_1 = require("firebase-functions/v2/firestore");
const app_1 = require("firebase-admin/app");
const messaging_1 = require("firebase-admin/messaging");
const firestore_2 = require("firebase-admin/firestore");
const params_1 = require("firebase-functions/params");
(0, app_1.initializeApp)();
const db = (0, firestore_2.getFirestore)();
const esewaSecret = (0, params_1.defineSecret)('ESEWA_SECRET');
const khaltiSecret = (0, params_1.defineSecret)('KHALTI_SECRET');
// Creates a payment intent record. Actual provider initiation must be implemented
// against the current official merchant API using server-side credentials.
exports.createPaymentIntent = (0, https_1.onCall)(async (request) => {
    if (!request.auth)
        throw new https_1.HttpsError('unauthenticated', 'Sign in required');
    const { bookingId, provider } = request.data;
    if (!bookingId || !['esewa', 'khalti'].includes(provider || '')) {
        throw new https_1.HttpsError('invalid-argument', 'Valid bookingId and provider required');
    }
    const booking = await db.doc(`bookings/${bookingId}`).get();
    if (!booking.exists || booking.data()?.customerId !== request.auth.uid) {
        throw new https_1.HttpsError('permission-denied', 'Booking not found or not yours');
    }
    const ref = db.collection('payments').doc();
    await ref.set({ bookingId, customerId: request.auth.uid, provider, status: 'initiated',
        currency: 'NPR', createdAt: firestore_2.FieldValue.serverTimestamp() });
    return { paymentId: ref.id, status: 'initiated',
        message: 'Payment provider checkout integration must be configured before live use.' };
});
// Provider callbacks must be authenticated, signature-verified and idempotent.
// Do not mark a payment successful from a client request.
exports.confirmProviderPayment = (0, https_1.onCall)({ secrets: [esewaSecret, khaltiSecret] }, async (request) => {
    if (!request.auth || request.auth.token.admin !== true) {
        throw new https_1.HttpsError('permission-denied', 'Only trusted server/admin process may confirm payments');
    }
    const { paymentId, providerReference } = request.data;
    if (!paymentId || !providerReference)
        throw new https_1.HttpsError('invalid-argument', 'Missing payment details');
    throw new https_1.HttpsError('failed-precondition', 'Implement provider API status lookup and signature verification before enabling confirmation.');
});
exports.notifyNewBooking = (0, firestore_1.onDocumentCreated)('bookings/{bookingId}', async (event) => {
    const booking = event.data?.data();
    if (!booking)
        return;
    const workerId = booking.workerId;
    if (!workerId)
        return;
    await db.collection('booking_events').add({
        bookingId: event.params.bookingId,
        workerId,
        event: 'new_booking',
        createdAt: firestore_2.FieldValue.serverTimestamp(),
    });
    const workerDoc = await db.collection('users').doc(workerId).get();
    const token = workerDoc.data()?.fcmToken;
    if (!token) {
        console.log(`No FCM token found for worker: ${workerId}`);
        return;
    }
    await (0, messaging_1.getMessaging)().send({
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
});
// Sync Realtime Database presence to Firestore worker profile.
exports.syncWorkerPresence = (0, database_1.onValueWritten)({
    ref: '/status/{uid}',
    instance: 'local-gig-finder-e0408-default-rtdb',
    region: 'asia-southeast1',
}, async (event) => {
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
        presenceUpdatedAt: firestore_2.FieldValue.serverTimestamp(),
    });
    console.log(`Worker ${uid} presence updated: ${isOnline}`);
});
//# sourceMappingURL=index.js.map