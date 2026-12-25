# Local Gig Finder

Flutter + Firebase starter project for a Nepal-focused local services marketplace.

## Included
- Flutter Android app foundation (customer/worker role selection, service discovery, worker profiles, booking flow, bilingual strings)
- Firebase Auth phone OTP integration
- Cloud Firestore data model and security rules
- Firebase Storage rules
- Cloud Functions TypeScript payment-verification skeleton for eSewa/Khalti
- Admin dashboard starter (React/Vite)

## Requirements
- Flutter stable + Android Studio
- Node.js 20+
- Firebase CLI
- Firebase project with Android app registered

## Setup
1. Install Flutter and run `flutter doctor`.
2. Create a Firebase project.
3. In Firebase Console, add an Android app with package name `com.localgigfinder.app`.
4. Install FlutterFire CLI and run:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   This generates `lib/firebase_options.dart`. Do not commit real credentials publicly.
5. Enable Phone sign-in in Firebase Authentication.
6. Create Cloud Firestore and Storage.
7. Copy `firestore.rules` and `storage.rules` into Firebase Console or deploy:
   ```bash
   firebase deploy --only firestore:rules,storage
   ```
8. Run the app:
   ```bash
   flutter pub get
   flutter run
   ```

## Cloud Functions
```bash
cd functions
npm install
npm run build
firebase deploy --only functions
```
Set payment secrets/configuration only on the server. Never put merchant secrets in Flutter:
```bash
firebase functions:secrets:set ESEWA_SECRET
firebase functions:secrets:set KHALTI_SECRET
```
The included payment functions are safe integration scaffolds, not production payment verification. Complete provider-specific signature/status verification using current official merchant documentation and test credentials before accepting real money.

## Admin dashboard
```bash
cd admin
npm install
npm run dev
```
Configure Firebase web app credentials in `admin/.env` (see `.env.example`). Restrict admin access with Firebase custom claims set by a trusted server process. Do not rely on a client-side role field alone.

## Firestore collections
- `users/{uid}`: profile and role (`customer`, `worker`, `admin`)
- `workers/{uid}`: worker profile, skills, service area, verification status, availability, GeoPoint
- `services/{serviceId}`: service categories
- `bookings/{bookingId}`: customer, worker, status, location, schedule, price
- `chats/{chatId}/messages/{messageId}`: booking-linked messages
- `reviews/{reviewId}`: completed-booking reviews
- `payments/{paymentId}`: payment state and provider reference
- `worker_locations/{uid}`: live location (only while a job is active)

## Production checklist
- Add App Check, abuse/rate limiting, phone OTP quotas and monitoring.
- Validate all booking/payment state transitions in Cloud Functions.
- Use server-side admin custom claims and audited moderation.
- Obtain consent before location tracking; track only during active jobs.
- Add privacy policy, terms, refund/cancellation policy and support contact.
- Test Android release signing, accessibility, low-bandwidth behavior and Nepali translations.
