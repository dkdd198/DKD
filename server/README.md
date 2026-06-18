# Pounds Logistics — Backend (Vercel)

Serverless functions that price and create delivery orders. They run on Vercel
but read/write the project's existing **Firebase** Firestore via the Admin SDK,
so accounts and the orders database stay on Firebase.

## Endpoints

Both require `Authorization: Bearer <Firebase ID token>`.

| Method | Path          | Purpose                                   |
|--------|---------------|-------------------------------------------|
| POST   | `/api/quote`  | Fare preview from coordinates             |
| POST   | `/api/orders` | Validate + price + create the order doc   |

Pricing logic lives in [`lib/pricing.js`](lib/pricing.js) and must stay in sync
with the size/type options shown in the app (`new_order_screen.dart`).

## Environment

Set **`FIREBASE_SERVICE_ACCOUNT`** to the full service-account JSON (one line):
Firebase Console → Project Settings → Service accounts → *Generate new private
key*. Add it in the Vercel dashboard (Settings → Environment Variables) and, for
local dev, in `.env.local`. **Never commit it.**

## Deploy

In the Vercel dashboard: New Project → import this GitHub repo → set **Root
Directory = `server`** → add the env var → Deploy. Pushes to the repo redeploy
automatically.

## Local / test

```bash
npm install
npm test           # pricing unit tests, no network
npx vercel dev     # run the endpoints locally (needs .env.local)
```
