// POST /api/admin/order-status — advance an order's status (admin only).
//
// Auth: header `x-admin-key: <ADMIN_API_KEY>`.
// Body: { orderId, status? }
//   - with status:  set it (must be a forward move, or "cancelled")
//   - without:      advance to the next stage in the pipeline
//
// Stamps the matching timestamp + a timeline entry, then pushes an FCM
// notification to the customer. This is the endpoint the swoove360 API will
// call to drive real-world status updates.

const {admin, requireAdminKey, initAdmin} = require("../../lib/firebase");
const {getFirestore, FieldValue, Timestamp} =
  require("firebase-admin/firestore");
const {sendError, rejectNonPost} = require("../../lib/respond");
const {badRequest} = require("../../lib/pricing");
const {resolveTarget, STATUS_FIELD, STATUS_MESSAGES} =
  require("../../lib/lifecycle");
const {notifyCustomer} = require("../../lib/notify");

module.exports = async (req, res) => {
  if (rejectNonPost(req, res)) return;
  try {
    requireAdminKey(req);
    initAdmin(); // admin path has no requireUid to bootstrap the SDK
    const {orderId, status} = req.body || {};
    if (!orderId) throw badRequest("orderId is required.");

    const ref = getFirestore(admin.app()).collection("orders").doc(orderId);
    const snap = await ref.get();
    if (!snap.exists) throw badRequest("Order not found.");

    const order = snap.data();
    const target = resolveTarget(order.status, status);

    const now = Timestamp.now();
    const update = {
      status: target,
      updatedAt: FieldValue.serverTimestamp(),
      timeline: FieldValue.arrayUnion({status: target, at: now}),
    };
    const field = STATUS_FIELD[target];
    if (field) update[field] = now;
    await ref.update(update);

    // Best-effort push — a notification failure must not undo the transition.
    let notified = 0;
    const msg = STATUS_MESSAGES[target];
    if (msg) {
      try {
        const r = await notifyCustomer(order.customerId, {
          title: msg.title,
          body: msg.body,
          data: {orderId, status: target, type: "order_status"},
        });
        notified = r.sent;
      } catch (e) {
        console.error("FCM send failed for order", orderId, e);
      }
    }

    res.status(200).json({orderId, status: target, notified});
  } catch (err) {
    sendError(res, err);
  }
};
