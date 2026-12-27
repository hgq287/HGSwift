# Mock Backend & Postman Setup

This folder gives you a realistic backend right on your machine, plus a ready-to-import Postman collection and OpenAPI spec that match the Swift DTOs in `Packages/Sources/Data/DTOs`.

## What Is Included

- `openapi.yaml` — OpenAPI 3.1 contract for every endpoint and error payload.
- `server/server.mjs` — Stateful local mock server written in pure Node.js (zero `npm install`).
- `server/smoke-test.mjs` — Automated self-test for the mock server.
- `postman/HGSwift-API-v1.postman_collection.json` — Postman Collection v2.1 with saved success & error examples and post-response token scripts.
- `postman/*.postman_environment.json` — Environments for `local-mock`, `postman-cloud-mock`, `dev`, `staging`, and `prod`.

## 1. Run the Local Mock Server

```bash
make mock
# or:
node mocks/server/server.mjs
```

The server starts on `http://localhost:4010` with a pre-seeded demo account:
- **Username:** `demo` (or `demo@hgswift.dev`)
- **Password:** `password123`

Reset all in-memory data back to the initial seed at any time:

```bash
curl -X POST http://localhost:4010/_mock/reset
```

## 2. Import into Postman

1. Open Postman and click **Import**.
2. Select `mocks/postman/HGSwift-API-v1.postman_collection.json` and the environment file you want (for example `local-mock.postman_environment.json`).
3. Choose the **Local Mock** environment in the top-right dropdown.
4. Run **Auth -> Login**. Its post-response script automatically saves `access_token` and `refresh_token` into your active environment so every other request works immediately.

### Using Postman Cloud Mock Server

1. In Postman, open the imported **HGSwift API v1** collection and click **Mock Collection**.
2. Copy the generated `https://<id>.mock.pstmn.io` URL into the **Postman Cloud Mock** environment's `base_url` variable.
3. Because every request already includes saved example responses (both success and error codes), Postman Cloud Mock works out of the box.

## 3. Simulating Error Scenarios & Latency

Both the local mock server and Postman Cloud Mock support scenario headers:

| Header | Example Value | Behavior |
|---|---|---|
| `x-mock-response-code` | `400`, `401`, `403`, `404`, `409`, `422`, `429`, `500` | Returns a matching error envelope |
| `x-mock-response-name` | `expired_token`, `rate_limited`, `empty_list`, `validation_error` | Triggers a named edge case |
| `x-mock-delay` | `500` | Adds simulated latency in milliseconds (local server) |

## 4. Run Smoke & Contract Tests

Run the Node mock server smoke tests:

```bash
make mock-test
```

Run the Swift contract tests (starts the mock server, tests the real `URLSessionHTTPClient`, `RemoteAuthRepository`, and `RemoteItemRepository` against `http://localhost:4010`, and stops the server):

```bash
make contract-test
```
