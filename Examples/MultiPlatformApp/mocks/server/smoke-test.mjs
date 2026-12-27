#!/usr/bin/env node
/**
 * Self-contained smoke test for mocks/server/server.mjs.
 * Starts an ephemeral server instance, verifies every endpoint and scenario, then exits.
 */

import assert from "node:assert/strict";
import { createMockServer } from "./server.mjs";

const server = createMockServer();

await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
const { port } = server.address();
const base = `http://127.0.0.1:${port}`;

async function request(path, options = {}) {
  const res = await fetch(`${base}${path}`, {
    ...options,
    headers: {
      "Content-Type": "application/json",
      ...(options.headers || {}),
    },
  });
  const text = await res.text();
  const json = text ? JSON.parse(text) : null;
  return { status: res.status, json };
}

try {
  // 1. Health & reset
  let r = await request("/health");
  assert.equal(r.status, 200);
  assert.equal(r.json.status, "ok");

  r = await request("/_mock/reset", { method: "POST" });
  assert.equal(r.status, 200);

  // 2. Login failure & success
  r = await request("/api/v1/auth/login", {
    method: "POST",
    body: JSON.stringify({ username: "demo", password: "wrong" }),
  });
  assert.equal(r.status, 401);
  assert.equal(r.json.error.code, "invalid_credentials");

  r = await request("/api/v1/auth/login", {
    method: "POST",
    body: JSON.stringify({ username: "demo", password: "password123" }),
  });
  assert.equal(r.status, 200);
  assert.equal(r.json.user.username, "demo");
  let { access_token: accessToken, refresh_token: refreshToken } = r.json.tokens;
  assert.ok(accessToken.split(".").length === 3, "access_token should be JWT formatted");

  // 3. Register + duplicate conflict
  r = await request("/api/v1/auth/register", {
    method: "POST",
    body: JSON.stringify({ username: "alice", email: "alice@example.com", password: "secret123" }),
  });
  assert.equal(r.status, 201);

  r = await request("/api/v1/auth/register", {
    method: "POST",
    body: JSON.stringify({ username: "alice", email: "alice@example.com", password: "secret123" }),
  });
  assert.equal(r.status, 409);

  // 4. Auth /me
  r = await request("/api/v1/auth/me", {
    headers: { Authorization: `Bearer ${accessToken}` },
  });
  assert.equal(r.status, 200);
  assert.equal(r.json.username, "demo");

  // 5. Items CRUD + pagination + search + favorite
  r = await request("/api/v1/items?page=1&per_page=2", {
    headers: { Authorization: `Bearer ${accessToken}` },
  });
  assert.equal(r.status, 200);
  assert.equal(r.json.items.length, 2);
  assert.equal(r.json.total, 3);

  r = await request("/api/v1/items", {
    method: "POST",
    headers: { Authorization: `Bearer ${accessToken}` },
    body: JSON.stringify({ title: "Contract Item", subtitle: "Created in smoke test", category: "Test" }),
  });
  assert.equal(r.status, 201);
  const createdId = r.json.id;

  r = await request(`/api/v1/items/${createdId}/favorite`, {
    method: "POST",
    headers: { Authorization: `Bearer ${accessToken}` },
  });
  assert.equal(r.status, 200);
  assert.equal(r.json.is_favorite, true);

  r = await request(`/api/v1/items/${createdId}`, {
    method: "PATCH",
    headers: { Authorization: `Bearer ${accessToken}` },
    body: JSON.stringify({ title: "Updated Item" }),
  });
  assert.equal(r.status, 200);
  assert.equal(r.json.title, "Updated Item");

  r = await request(`/api/v1/items/${createdId}`, {
    method: "DELETE",
    headers: { Authorization: `Bearer ${accessToken}` },
  });
  assert.equal(r.status, 204);

  // 6. Scenario headers
  for (const code of [400, 401, 403, 404, 409, 422, 429, 500]) {
    r = await request("/api/v1/items", {
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "x-mock-response-code": String(code),
      },
    });
    assert.equal(r.status, code);
    assert.ok(r.json.error.message);
  }

  r = await request("/api/v1/items", {
    headers: {
      Authorization: `Bearer ${accessToken}`,
      "x-mock-response-name": "empty_list",
    },
  });
  assert.equal(r.status, 200);
  assert.equal(r.json.items.length, 0);

  // 7. Refresh rotates token & revokes old token
  r = await request("/api/v1/auth/refresh", {
    method: "POST",
    body: JSON.stringify({ refresh_token: refreshToken }),
  });
  assert.equal(r.status, 200);
  const oldAccessToken = accessToken;
  accessToken = r.json.access_token;
  refreshToken = r.json.refresh_token;

  r = await request("/api/v1/auth/me", {
    headers: { Authorization: `Bearer ${oldAccessToken}` },
  });
  assert.equal(r.status, 401);

  // 8. Logout revokes session
  r = await request("/api/v1/auth/logout", {
    method: "POST",
    headers: { Authorization: `Bearer ${accessToken}` },
    body: JSON.stringify({ refresh_token: refreshToken }),
  });
  assert.equal(r.status, 204);

  r = await request("/api/v1/auth/me", {
    headers: { Authorization: `Bearer ${accessToken}` },
  });
  assert.equal(r.status, 401);

  console.log("All mock server smoke tests passed!");
} finally {
  server.close();
}
