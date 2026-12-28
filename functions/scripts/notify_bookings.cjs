
const admin = require('firebase-admin');

const serviceAccount = JSON.parse(
  process.env.FIREBASE_SERVICE_ACCOUNT
);

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: process.env.FIREBASE_PROJECT_ID,
});

const db = admin.firestore();
const messaging = admin.messaging();

async function main() {
  const snapshot = await db.collection('bookings')
    .where('status', '==', 'requested')
    .get();

  for (const doc of snapshot.docs) {
    const booking = doc.data();

    if (booking.notificationSentAt) continue;

    const workerId = booking.workerId;
    if (!workerId) continue;

    const workerDoc = await db.collection('users').doc(workerId).get();
    const token = workerDoc.data()?.fcmToken;

    if (!token) {
      console.log(`No FCM token for worker: ${workerId}`);
      continue;
    }

    await messaging.send({
      token,
      notification: {
        title: 'New Booking Received!',
        body: `You have a new booking for ${booking.serviceName || 'your service'}.`,
      },
      data: {
        bookingId: doc.id,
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

    await doc.ref.update({
      notificationSentAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    console.log(`Notification sent for booking: ${doc.id}`);
  }
}

main().catch((error) => {
  console.error('Notification job failed:', error);
  process.exit(1);
});
