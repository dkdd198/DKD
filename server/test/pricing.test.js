// Plain-node tests for the pricing logic: `npm test` inside server/.
const assert = require("node:assert");
const {computeQuote} = require("../lib/pricing");

const accraCentral = {lat: 5.6037, lng: -0.187};
const eastLegon = {lat: 5.636, lng: -0.1633};
const tema = {lat: 5.6698, lng: -0.0166}; // ~20 km from Accra central

// Short hop (< 5 km included): fare equals base + modifier exactly.
let q = computeQuote({
  pickup: accraCentral, dropoff: eastLegon,
  packageSize: "medium", deliveryType: "standard",
});
assert.strictEqual(q.fare, 28, `short-hop medium/standard: ${q.fare}`);

// Express adds 10, postal subtracts 6.
q = computeQuote({
  pickup: accraCentral, dropoff: eastLegon,
  packageSize: "small", deliveryType: "express",
});
assert.strictEqual(q.fare, 28, `short-hop small/express: ${q.fare}`);
q = computeQuote({
  pickup: accraCentral, dropoff: eastLegon,
  packageSize: "large", deliveryType: "postal",
});
assert.strictEqual(q.fare, 36, `short-hop large/postal: ${q.fare}`);

// Long trip: distance beyond 5 km is charged at 1.2/km.
q = computeQuote({
  pickup: accraCentral, dropoff: tema,
  packageSize: "medium", deliveryType: "standard",
});
assert.ok(q.distanceKm > 15 && q.distanceKm < 25, `Accra→Tema km: ${q.distanceKm}`);
assert.ok(q.fare > 28, `Accra→Tema fare should exceed base: ${q.fare}`);
assert.strictEqual(q.fare * 2, Math.round(q.fare * 2), "fare rounds to 0.50");

// Invalid inputs throw, and carry a 400 status for the HTTP layer.
for (const bad of [
  {pickup: null, dropoff: tema, packageSize: "small", deliveryType: "standard"},
  {pickup: accraCentral, dropoff: tema, packageSize: "huge", deliveryType: "standard"},
  {pickup: accraCentral, dropoff: tema, packageSize: "small", deliveryType: "teleport"},
  {pickup: {lat: 5.6, lng: -0.18}, dropoff: {lat: 55.7, lng: 37.6}, // Accra→Moscow
    packageSize: "small", deliveryType: "standard"},
]) {
  assert.throws(() => computeQuote(bad), (e) => e.status === 400,
    `expected 400 for ${JSON.stringify(bad)}`);
}

console.log("pricing.test.js: all assertions passed");
