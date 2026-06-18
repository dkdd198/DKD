// POST /api/quote — fare preview for the order wizard's estimate step.
// Body: { pickup:{lat,lng}, dropoff:{lat,lng}, packageSize, deliveryType }
// Returns: { fare, distanceKm, breakdown }

const {requireUid} = require("../lib/firebase");
const {computeQuote} = require("../lib/pricing");
const {sendError, rejectNonPost} = require("../lib/respond");

module.exports = async (req, res) => {
  if (rejectNonPost(req, res)) return;
  try {
    await requireUid(req);
    const {pickup, dropoff, packageSize, deliveryType} = req.body || {};
    const quote = computeQuote({pickup, dropoff, packageSize, deliveryType});
    res.status(200).json(quote);
  } catch (err) {
    sendError(res, err);
  }
};
