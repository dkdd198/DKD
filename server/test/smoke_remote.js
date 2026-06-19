// Hits the deployed Vercel endpoints with no auth token. We EXPECT 401
// ("You must be signed in.") — that proves the function is live, the Root
// Directory was set to server/, and the env var loaded. 404 = wrong root dir;
// 500 = bad/missing FIREBASE_SERVICE_ACCOUNT.
const base = process.argv[2] || "https://dkd-bice.vercel.app";

(async () => {
  for (const path of ["/api/quote", "/api/orders"]) {
    try {
      const r = await fetch(base + path, {
        method: "POST",
        headers: {"Content-Type": "application/json"},
        body: JSON.stringify({}),
      });
      const text = await r.text();
      console.log(`${path} -> ${r.status} ${text.slice(0, 200)}`);
    } catch (e) {
      console.log(`${path} -> request failed: ${e.message}`);
    }
  }
})();
