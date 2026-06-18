# SwiftDrop — Setup Guide

## 1. Firebase Project

1. Go to [console.firebase.google.com](https://console.firebase.google.com) and create a project.
2. Enable these services:
   - **Authentication** → Sign-in methods: Email/Password, Google, Apple, Phone
   - **Firestore Database** → Start in test mode
   - **Realtime Database** → Start in test mode
3. Install the FlutterFire CLI and run:
   ```sh
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   This overwrites `lib/firebase_options.dart` with your real values.

## 2. Google Maps

Add your Google Maps API key:

**Android** — `android/app/src/main/AndroidManifest.xml`:
```xml
<meta-data
  android:name="com.google.android.geo.API_KEY"
  android:value="YOUR_KEY"/>
```

**iOS** — `ios/Runner/AppDelegate.swift`:
```swift
GMSServices.provideAPIKey("YOUR_KEY")
```

## 3. Apple Sign-In (iOS only)

In Xcode: Targets → Runner → Signing & Capabilities → **+ Sign In with Apple**

## 4. Install dependencies

```sh
flutter pub get
```

## 5. Run

```sh
flutter run
```

---

## Integration SDK

### Flutter (embed widget)

```dart
import 'package:delivery_app/sdk/swiftdrop_sdk.dart';

// In main()
SwiftDropSdk.initialize(apiKey: 'YOUR_KEY');

// Anywhere in your widget tree
SwiftDropWidget(
  customerId: currentUser.id,
  primaryColor: Colors.blue,
  onOrderPlaced: (orderId) => print('Placed: $orderId'),
  onStatusChanged: (orderId, status) => print('$orderId → $status'),
)
```

### REST API (via Firebase Cloud Functions)

Deploy the included Cloud Functions to expose:

| Endpoint | Method | Description |
|---|---|---|
| `/orders` | POST | Create a new order |
| `/orders/:id` | GET | Get order details |
| `/orders/:id/cancel` | POST | Cancel an order |
| `/orders/customer/:uid` | GET | List customer orders |

### WebView embed

Host the Flutter web build (`flutter build web`) and load it in a WebView:

```dart
WebViewWidget(
  controller: WebViewController()
    ..loadRequest(Uri.parse('https://your-domain.com/order?customer_id=123'))
)
```

---

## Firestore Security Rules

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid} {
      allow read, write: if request.auth.uid == uid;
    }
    match /orders/{orderId} {
      allow read: if request.auth.uid == resource.data.customerId
                  || request.auth.uid == resource.data.driverId;
      allow create: if request.auth != null;
      allow update: if request.auth.uid == resource.data.customerId
                    || request.auth.uid == resource.data.driverId;
    }
  }
}
```
