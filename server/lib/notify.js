// Sends an FCM push to a customer's registered devices.
//
// Device tokens live on the user doc as users/{uid}.fcmTokens (the app writes
// them on sign-in). We multicast to all of them and prune any the FCM service
// reports as dead, so the array self-cleans over time.

const {admin} = require("./firebase");
const {getFirestore, FieldValue} = require("firebase-admin/firestore");

const DEAD_TOKEN_CODES = new Set([
  "messaging/registration-token-not-registered",
  "messaging/invalid-registration-token",
  "messaging/invalid-argument",
]);

async function notifyCustomer(uid, {title, body, data}) {
  const db = getFirestore(admin.app());
  const userRef = db.collection("users").doc(uid);
  const snap = await userRef.get();
  const tokens = (snap.exists && snap.get("fcmTokens")) || [];
  if (!tokens.length) return {sent: 0, tokens: 0};

  // FCM data values must be strings.
  const stringData = Object.fromEntries(
    Object.entries(data || {}).map(([k, v]) => [k, String(v)]),
  );

  const resp = await admin.messaging().sendEachForMulticast({
    tokens,
    notification: {title, body},
    data: stringData,
    android: {priority: "high", notification: {sound: "default"}},
  });

  const dead = [];
  resp.responses.forEach((r, i) => {
    if (!r.success && r.error && DEAD_TOKEN_CODES.has(r.error.code)) {
      dead.push(tokens[i]);
    }
  });
  if (dead.length) {
    await userRef.update({fcmTokens: FieldValue.arrayRemove(...dead)});
  }
  return {sent: resp.successCount, tokens: tokens.length};
}

module.exports = {notifyCustomer};
