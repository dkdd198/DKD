// Step an order through its lifecycle from the command line.
//
//   ADMIN_API_KEY=<key> node advance.js <orderId>            # advance one step
//   ADMIN_API_KEY=<key> node advance.js <orderId> delivered  # jump to a status
//   ADMIN_API_KEY=<key> node advance.js <orderId> --all      # run to delivered
//
// BASE defaults to the production URL; override with BASE=... for local dev.

const base = process.env.BASE || "https://dkd-bice.vercel.app";
const key = process.env.ADMIN_API_KEY;
const [, , orderId, arg] = process.argv;

if (!key) {
  console.error("Set ADMIN_API_KEY (same value as in Vercel).");
  process.exit(1);
}
if (!orderId) {
  console.error("Usage: node advance.js <orderId> [status|--all]");
  process.exit(1);
}

async function step(status) {
  const r = await fetch(base + "/api/admin/order-status", {
    method: "POST",
    headers: {"Content-Type": "application/json", "x-admin-key": key},
    body: JSON.stringify({orderId, ...(status ? {status} : {})}),
  });
  const data = await r.json();
  if (!r.ok) throw new Error(`${r.status} ${JSON.stringify(data)}`);
  console.log(`-> ${data.status}  (pushed to ${data.notified} device(s))`);
  return data.status;
}

(async () => {
  try {
    if (arg === "--all") {
      let status = null;
      do {
        status = await step();
      } while (status !== "delivered");
    } else {
      await step(arg);
    }
  } catch (e) {
    console.error("Failed:", e.message);
    process.exit(1);
  }
})();
