// Firebase Admin bootstrap + auth-token verification for the Vercel functions.
//
// Unlike Cloud Functions, Vercel has no ambient Firebase credentials, so we
// load a service-account key from the FIREBASE_SERVICE_ACCOUNT environment
// variable (set in the Vercel dashboard — never commit it). The whole JSON key
// file goes in as a single value; JSON.parse rebuilds it, newlines and all.

const admin = require("firebase-admin");

function initAdmin() {
  if (admin.apps.length) return admin.app();
  const raw = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (!raw) {
    throw new Error(
      "FIREBASE_SERVICE_ACCOUNT is not set. Add the service-account JSON to " +
        "the Vercel project's environment variables.",
    );
  }
  let serviceAccount;
  try {
    serviceAccount = JSON.parse(raw);
  } catch (e) {
    throw new Error("FIREBASE_SERVICE_ACCOUNT is not valid JSON.");
  }
  return admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
  });
}

// Reads "Authorization: Bearer <idToken>", verifies it, returns the uid.
// Throws a 401-tagged Error when missing or invalid.
async function requireUid(req) {
  initAdmin();
  const header = req.headers.authorization || "";
  const match = /^Bearer (.+)$/.exec(header);
  if (!match) {
    throw Object.assign(new Error("You must be signed in."), {status: 401});
  }
  try {
    const decoded = await admin.auth().verifyIdToken(match[1]);
    return decoded.uid;
  } catch (e) {
    throw Object.assign(new Error("Your session is invalid or expired."), {
      status: 401,
    });
  }
}

// Guards admin-only endpoints (status transitions). Checks the x-admin-key
// header against the ADMIN_API_KEY env var. This is what the swoove360 API (or
// a manual trigger) presents — distinct from a customer's Firebase ID token.
function requireAdminKey(req) {
  const expected = process.env.ADMIN_API_KEY;
  if (!expected) {
    throw Object.assign(
      new Error("ADMIN_API_KEY is not set on the server."),
      {status: 500},
    );
  }
  const provided = req.headers["x-admin-key"];
  if (!provided || provided !== expected) {
    throw Object.assign(new Error("Admin key required."), {status: 401});
  }
}

module.exports = {admin, initAdmin, requireUid, requireAdminKey};
