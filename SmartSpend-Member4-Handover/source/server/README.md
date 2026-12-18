# SmartSpend AI proxy

This small Node.js server keeps the Gemini key outside the Flutter app. It uses
Node 20.6+ built-in HTTP and `fetch`, so no server packages are needed.

## Run locally

1. Copy `.env.example` to `.env` and set `GEMINI_API_KEY` from Google AI Studio.
2. Set `GEMINI_MODEL` to a model available to your key.
3. Start the service:

   ```sh
   cd server
   npm start
   ```

The health check is `GET http://localhost:8787/health`. Never put the key in
Flutter's `--dart-define`, source control, or a mobile build.

## Flutter connection

- Android emulator: `flutter run --dart-define=AI_PROXY_URL=http://10.0.2.2:8787`
- Physical phone: use the computer's LAN IP instead of `10.0.2.2`; both devices
  must be on the same network. Set `HOST=0.0.0.0` and allow port 8787 on the
  computer firewall for this local test.
- Hosted proxy: set `AI_PROXY_URL` to its HTTPS base URL and restrict
  `ALLOWED_ORIGIN` to the expected web origin when applicable.

## Endpoints

- `POST /api/extract` with `{ "text": "..." }`
- `POST /api/extract-batch` with `{ "text": "...", "current_date": "YYYY-MM-DD" }`
- `POST /api/extract-receipt` with `{ "image_base64": "...", "mime_type": "image/jpeg" }`
- `POST /api/explain` with `{ "summary": { ... } }`

The batch endpoint returns a `transactions` array. Single extraction and receipt
responses contain a `transaction` object. Each proposal includes `amount`,
`type`, `category`, `date`, and `description` and is reviewed before saving.

Run `npm test` to check batch validation. The local proxy is intended for
development. Add authentication and rate limiting before exposing it publicly.
