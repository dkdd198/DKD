// Fare pricing — the single source of truth. The app shows these numbers but
// never decides them; both /api/quote and /api/orders go through computeQuote.
//
// Model: base price by package size, +/- delivery-type modifier, and a per-km
// charge for distance beyond the included radius. Values are GH₵ and must stay
// in sync with the option labels in new_order_screen.dart (_sizes /
// _deliveryTypes show the size base and type modifier to the user).

const SIZE_BASE = {
  small: 18,
  medium: 28,
  large: 42,
};

const TYPE_MODIFIER = {
  standard: 0,
  express: 10,
  postal: -6,
};

const INCLUDED_KM = 5; // distance covered by the base price
const PER_KM = 1.2; // GH₵ per km beyond INCLUDED_KM
const MAX_DISTANCE_KM = 500; // sanity cap — beyond this the coords are junk

// A bad-input error the HTTP layer turns into a 400 (vs an unexpected 500).
function badRequest(message) {
  return Object.assign(new Error(message), {status: 400});
}

function haversineKm(a, b) {
  const toRad = (deg) => (deg * Math.PI) / 180;
  const r = 6371;
  const dLat = toRad(b.lat - a.lat);
  const dLng = toRad(b.lng - a.lng);
  const h =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(a.lat)) * Math.cos(toRad(b.lat)) * Math.sin(dLng / 2) ** 2;
  return r * 2 * Math.asin(Math.sqrt(h));
}

function isValidCoords(c) {
  return (
    c != null &&
    typeof c.lat === "number" &&
    typeof c.lng === "number" &&
    Number.isFinite(c.lat) &&
    Number.isFinite(c.lng) &&
    Math.abs(c.lat) <= 90 &&
    Math.abs(c.lng) <= 180
  );
}

/**
 * Computes the fare. Throws a 400-tagged Error when the inputs are invalid.
 *
 * @returns {{fare: number, distanceKm: number, breakdown: object}}
 */
function computeQuote({pickup, dropoff, packageSize, deliveryType}) {
  if (!isValidCoords(pickup) || !isValidCoords(dropoff)) {
    throw badRequest("Pickup and dropoff coordinates are required.");
  }
  const base = SIZE_BASE[packageSize];
  if (base === undefined) {
    throw badRequest(`Unknown package size "${packageSize}".`);
  }
  const modifier = TYPE_MODIFIER[deliveryType];
  if (modifier === undefined) {
    throw badRequest(`Unknown delivery type "${deliveryType}".`);
  }

  const distanceKm = haversineKm(pickup, dropoff);
  if (distanceKm > MAX_DISTANCE_KM) {
    throw badRequest("Route is outside the service area.");
  }

  const distanceFee = Math.max(0, distanceKm - INCLUDED_KM) * PER_KM;
  // Round to the nearest 0.50 so prices stay tidy on receipts.
  const fare = Math.round((base + modifier + distanceFee) * 2) / 2;

  return {
    fare,
    distanceKm: Math.round(distanceKm * 10) / 10,
    breakdown: {
      base,
      typeModifier: modifier,
      distanceFee: Math.round(distanceFee * 100) / 100,
    },
  };
}

module.exports = {computeQuote, badRequest, SIZE_BASE, TYPE_MODIFIER};
