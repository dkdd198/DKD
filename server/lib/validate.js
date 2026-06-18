// Input sanitizing for order payloads. All failures throw 400-tagged Errors
// so the HTTP layer can return a clean "invalid request" to the app.

const {badRequest} = require("./pricing");

/** Trims a free-text field and enforces a length cap. */
function cleanText(value, field, maxLen, {required = false} = {}) {
  if (value == null || value === "") {
    if (required) throw badRequest(`${field} is required.`);
    return null;
  }
  if (typeof value !== "string") throw badRequest(`${field} must be text.`);
  const trimmed = value.trim();
  if (required && trimmed.length === 0) throw badRequest(`${field} is required.`);
  if (trimmed.length > maxLen) throw badRequest(`${field} is too long.`);
  return trimmed.length > 0 ? trimmed : null;
}

/** Validates an order location payload and returns the sanitized map. */
function cleanLocation(loc, label) {
  if (loc == null || typeof loc !== "object") {
    throw badRequest(`${label} location is required.`);
  }
  const out = {
    address: cleanText(loc.address, `${label} address`, 300, {required: true}),
    coordinates: loc.coordinates,
  };
  const landmark = cleanText(loc.landmark, `${label} landmark`, 200);
  const contactName = cleanText(loc.contactName, `${label} contact name`, 100);
  const contactPhone = cleanText(loc.contactPhone, `${label} contact phone`, 30);
  if (landmark) out.landmark = landmark;
  if (contactName) out.contactName = contactName;
  if (contactPhone) out.contactPhone = contactPhone;
  return out;
}

module.exports = {cleanText, cleanLocation};
