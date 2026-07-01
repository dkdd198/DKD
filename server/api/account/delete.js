// POST /api/account/delete — permanently deletes the signed-in user's account.
//
// Uses the Admin SDK (bypasses Firestore rules) so it can remove data the
// client cannot: the user's orders, their profile doc, their phone_index
// entry, and finally the Firebase Auth user itself. The Admin SDK's deleteUser
// needs no recent re-login, so this avoids the client "requires-recent-login".
//
// Auth: Authorization: Bearer <Firebase ID token> (the account being deleted).
// Returns: { deleted: true, orders: <count> }

const {admin, requireUid} = require("../../lib/firebase");
const {sendError, rejectNonPost} = require("../../lib/respond");
const {getFirestore} = require("firebase-admin/firestore");

module.exports = async (req, res) => {
  if (rejectNonPost(req, res)) return;
  try {
    const uid = await requireUid(req);
    const db = getFirestore(admin.app());

    // Look up the phone so we can clear the Mobile-login index.
    let phoneKey = null;
    const userSnap = await db.collection("users").doc(uid).get();
    const phone = userSnap.exists ? userSnap.get("phoneNumber") : null;
    if (phone) {
      const digits = String(phone).replace(/\D/g, "");
      phoneKey = digits.startsWith("233")
        ? digits
        : `233${digits.replace(/^0/, "")}`;
    }

    // Delete the user's orders in batches (Firestore caps a batch at 500 ops).
    const ordersSnap = await db
      .collection("orders")
      .where("customerId", "==", uid)
      .get();
    const orderDocs = ordersSnap.docs;
    for (let i = 0; i < orderDocs.length; i += 450) {
      const batch = db.batch();
      orderDocs.slice(i, i + 450).forEach((d) => batch.delete(d.ref));
      await batch.commit();
    }

    // Delete the profile doc + phone index together.
    const finalBatch = db.batch();
    finalBatch.delete(db.collection("users").doc(uid));
    if (phoneKey) finalBatch.delete(db.collection("phone_index").doc(phoneKey));
    await finalBatch.commit();

    // Finally remove the Auth user (no recent-login requirement).
    await admin.auth().deleteUser(uid);

    res.status(200).json({deleted: true, orders: orderDocs.length});
  } catch (err) {
    sendError(res, err);
  }
};
