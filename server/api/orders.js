// POST /api/orders — validates, prices, and writes the order document.
//
// The order is written here with the Admin SDK (which bypasses Firestore
// rules); firestore.rules denies client-side order creation so the fare can't
// be tampered with. The signed-in user (from the ID token) is the customer.
//
// Body: { pickup, dropoff, packageSize, deliveryType, packageDescription?, notes? }
// Returns: { orderId, estimatedFare, distanceKm }

const {admin, requireUid} = require("../lib/firebase");
const {computeQuote} = require("../lib/pricing");
const {cleanText, cleanLocation} = require("../lib/validate");
const {sendError, rejectNonPost} = require("../lib/respond");
const {getFirestore, FieldValue, Timestamp} =
  require("firebase-admin/firestore");

module.exports = async (req, res) => {
  if (rejectNonPost(req, res)) return;
  try {
    const uid = await requireUid(req);
    const data = req.body || {};

    const pickup = cleanLocation(data.pickup, "Pickup");
    const dropoff = cleanLocation(data.dropoff, "Dropoff");
    const {packageSize, deliveryType} = data;

    const quote = computeQuote({
      pickup: pickup.coordinates,
      dropoff: dropoff.coordinates,
      packageSize,
      deliveryType,
    });

    const order = {
      customerId: uid,
      pickup,
      dropoff,
      status: "pending",
      estimatedFare: quote.fare,
      distanceKm: quote.distanceKm,
      fareBreakdown: quote.breakdown,
      packageSize,
      deliveryType,
      createdAt: FieldValue.serverTimestamp(),
      // Seed the lifecycle timeline (serverTimestamp can't go inside an array).
      timeline: [{status: "pending", at: Timestamp.now()}],
    };
    const packageDescription =
      cleanText(data.packageDescription, "Package description", 200);
    const notes = cleanText(data.notes, "Notes", 500);
    if (packageDescription) order.packageDescription = packageDescription;
    if (notes) order.notes = notes;

    // initAdmin() already ran inside requireUid, so the default app exists.
    const ref = await getFirestore(admin.app()).collection("orders").add(order);
    res.status(200).json({
      orderId: ref.id,
      estimatedFare: quote.fare,
      distanceKm: quote.distanceKm,
    });
  } catch (err) {
    sendError(res, err);
  }
};
