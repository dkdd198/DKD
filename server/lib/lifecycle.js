// Order status lifecycle: the forward pipeline, the timestamp field each status
// stamps, and the customer-facing push message for each transition.
//
// For now transitions are driven by the admin endpoint (and later by the
// swoove360 API). The flow is linear; "cancelled" is reachable from any
// non-terminal status.

const {badRequest} = require("./pricing");

const FLOW = ["pending", "accepted", "picked_up", "in_transit", "delivered"];
const TERMINAL = new Set(["delivered", "cancelled"]);

// status -> the dedicated timestamp field it sets on the order doc.
const STATUS_FIELD = {
  accepted: "acceptedAt",
  picked_up: "pickedUpAt",
  in_transit: "inTransitAt",
  delivered: "deliveredAt",
  cancelled: "cancelledAt",
};

// status -> push notification copy sent to the customer.
const STATUS_MESSAGES = {
  accepted: {
    title: "Rider assigned 🛵",
    body: "A rider has accepted your delivery and is heading to pickup.",
  },
  picked_up: {
    title: "Package picked up 📦",
    body: "Your package has been picked up and is on its way.",
  },
  in_transit: {
    title: "On the way 🚚",
    body: "Your package is in transit to the destination.",
  },
  delivered: {
    title: "Delivered ✅",
    body: "Your package has been delivered. Thanks for using Pounds!",
  },
  cancelled: {
    title: "Order cancelled",
    body: "Your order has been cancelled.",
  },
};

function nextStatus(current) {
  const i = FLOW.indexOf(current);
  if (i === -1 || i >= FLOW.length - 1) return null;
  return FLOW[i + 1];
}

// Decides the status to move to. Without `requested`, advances one step.
// Throws a 400 for illegal moves (already finalized, backward, unknown).
function resolveTarget(current, requested) {
  if (TERMINAL.has(current)) {
    throw badRequest(`Order is already ${current}; it can't change.`);
  }
  if (!requested) {
    const t = nextStatus(current);
    if (!t) throw badRequest("Order has no next status.");
    return t;
  }
  if (requested === "cancelled") return "cancelled";
  if (!FLOW.includes(requested)) {
    throw badRequest(`Unknown status "${requested}".`);
  }
  if (FLOW.indexOf(requested) <= FLOW.indexOf(current)) {
    throw badRequest(`Cannot move backward from ${current} to ${requested}.`);
  }
  return requested;
}

module.exports = {
  FLOW,
  TERMINAL,
  STATUS_FIELD,
  STATUS_MESSAGES,
  nextStatus,
  resolveTarget,
};
