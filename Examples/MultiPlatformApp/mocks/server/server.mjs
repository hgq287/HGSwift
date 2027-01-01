#!/usr/bin/env node
/**
 * Stateful local mock server for MultiPlatformApp (HGSwift).
 * Uses only Node.js built-in modules — no npm install required.
 *
 * Run:
 *   node mocks/server/server.mjs
 *   PORT=4010 node mocks/server/server.mjs
 */

import http from "node:http";
import crypto from "node:crypto";
import path from "node:path";
import { fileURLToPath, URL } from "node:url";

const PORT = Number(process.env.PORT || 4010);
const HOST = process.env.HOST || "127.0.0.1";
const ACCESS_TOKEN_TTL_SECONDS = 3600;
const JWT_SECRET = "hgswift-local-mock-secret";

function isoNow(offsetSeconds = 0) {
  return new Date(Date.now() + offsetSeconds * 1000).toISOString().replace(/\.\d{3}Z$/, "Z");
}

function base64url(input) {
  const buf = typeof input === "string" ? Buffer.from(input, "utf8") : input;
  return buf.toString("base64url");
}

function signMockJWT(payload) {
  const header = base64url(JSON.stringify({ alg: "HS256", typ: "JWT" }));
  const body = base64url(JSON.stringify(payload));
  const signature = crypto
    .createHmac("sha256", JWT_SECRET)
    .update(`${header}.${body}`)
    .digest("base64url");
  return `${header}.${body}.${signature}`;
}

// In-memory stateful store
let state;

function resetState() {
  const now = isoNow();
  const demoUser = {
    id: "user-demo-1",
    username: "demo",
    email: "demo@hgswift.dev",
    display_name: "Demo User",
    created_at: now,
  };

  state = {
    usersByUsername: new Map([
      ["demo", { user: demoUser, password: "password123" }],
    ]),
    usersByEmail: new Map([
      ["demo@hgswift.dev", { user: demoUser, password: "password123" }],
    ]),
    accessTokens: new Map(),   // token -> { userId, expiresAtMs }
    refreshTokens: new Map(),  // token -> { userId, accessToken }
    items: [
      {
        id: "item-1",
        title: "Clean Architecture Modules",
        subtitle: "Domain, Core, Data, DesignSystem, and Features split into local Swift packages.",
        category: "Architecture",
        is_favorite: true,
        updated_at: isoNow(-300),
      },
      {
        id: "item-2",
        title: "Cross-Platform SwiftUI",
        subtitle: "One shared UI and navigation layer powering both iOS and macOS apps.",
        category: "UI",
        is_favorite: false,
        updated_at: isoNow(-200),
      },
      {
        id: "item-3",
        title: "Postman Mock Backend",
        subtitle: "Stateful local server and Postman collection aligned with Swift DTOs.",
        category: "Backend",
        is_favorite: false,
        updated_at: isoNow(-100),
      },
    ],
  };
}

resetState();

function issueTokens(user) {
  const expiresAtMs = Date.now() + ACCESS_TOKEN_TTL_SECONDS * 1000;
  const accessToken = signMockJWT({
    sub: user.id,
    username: user.username,
    iat: Math.floor(Date.now() / 1000),
    exp: Math.floor(expiresAtMs / 1000),
    jti: crypto.randomUUID(),
  });
  const refreshToken = `rt_${crypto.randomBytes(24).toString("hex")}`;

  state.accessTokens.set(accessToken, { userId: user.id, expiresAtMs });
  state.refreshTokens.set(refreshToken, { userId: user.id, accessToken });

  return {
    access_token: accessToken,
    refresh_token: refreshToken,
    expires_in: ACCESS_TOKEN_TTL_SECONDS,
    expires_at: new Date(expiresAtMs).toISOString().replace(/\.\d{3}Z$/, "Z"),
  };
}

function findUserById(userId) {
  for (const record of state.usersByUsername.values()) {
    if (record.user.id === userId) return record.user;
  }
  return null;
}

function sendJSON(res, statusCode, payload, extraHeaders = {}) {
  const body = statusCode === 204 ? "" : JSON.stringify(payload, null, 2);
  const headers = {
    "Content-Type": "application/json; charset=utf-8",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type, Authorization, x-mock-response-code, x-mock-response-name, x-mock-delay",
    "Access-Control-Allow-Methods": "GET, POST, PUT, PATCH, DELETE, OPTIONS",
    ...extraHeaders,
  };
  res.writeHead(statusCode, headers);
  res.end(body);
}

function sendError(res, statusCode, code, message, details = undefined) {
  const error = { code, message };
  if (details !== undefined) error.details = details;
  sendJSON(res, statusCode, { error });
}

function readJSONBody(req) {
  return new Promise((resolve, reject) => {
    let raw = "";
    req.on("data", (chunk) => {
      raw += chunk;
      if (raw.length > 1_000_000) {
        reject(new Error("Payload too large"));
      }
    });
    req.on("end", () => {
      if (!raw.trim()) return resolve({});
      try {
        resolve(JSON.parse(raw));
      } catch {
        reject(new Error("Invalid JSON body"));
      }
    });
    req.on("error", reject);
  });
}

function authenticate(req, res) {
  const auth = req.headers["authorization"] || "";
  if (!auth.startsWith("Bearer ")) {
    sendError(res, 401, "unauthorized", "Missing Bearer access token.");
    return null;
  }
  const token = auth.slice("Bearer ".length).trim();
  const entry = state.accessTokens.get(token);
  if (!entry || entry.expiresAtMs <= Date.now()) {
    sendError(res, 401, "token_expired", "Access token is invalid or has expired.");
    return null;
  }
  const user = findUserById(entry.userId);
  if (!user) {
    sendError(res, 401, "unauthorized", "User account no longer exists.");
    return null;
  }
  return { user, token };
}

function handleForcedScenario(req, res) {
  const forcedName = (req.headers["x-mock-response-name"] || "").toString().toLowerCase();
  const forcedCode = (req.headers["x-mock-response-code"] || "").toString().trim();

  if (forcedName === "empty_list") {
    sendJSON(res, 200, { items: [], page: 1, per_page: 20, total: 0, total_pages: 0 });
    return true;
  }
  if (forcedName === "expired_token") {
    sendError(res, 401, "token_expired", "Your access token has expired.");
    return true;
  }
  if (forcedName === "rate_limited") {
    sendError(res, 429, "rate_limited", "Too many requests. Please slow down and try again.", { retry_after: 30 });
    return true;
  }
  if (forcedName === "validation_error") {
    sendError(res, 422, "validation_error", "One or more fields are invalid.", { field: "title" });
    return true;
  }

  if (!forcedCode) return false;

  const codeMap = {
    "400": ["bad_request", "The request could not be understood."],
    "401": ["unauthorized", "Authentication is required or has expired."],
    "403": ["forbidden", "You do not have permission to access this resource."],
    "404": ["not_found", "The requested resource was not found."],
    "409": ["conflict", "This resource already exists."],
    "422": ["validation_error", "Request validation failed."],
    "429": ["rate_limited", "Rate limit exceeded. Try again shortly."],
    "500": ["internal_error", "Simulated server error."],
  };

  if (codeMap[forcedCode]) {
    const [errCode, message] = codeMap[forcedCode];
    sendError(res, Number(forcedCode), errCode, message);
    return true;
  }

  return false;
}

export function createMockServer() {
  return http.createServer(async (req, res) => {
    const method = req.method || "GET";
    const parsedUrl = new URL(req.url || "/", `http://${req.headers.host || "localhost"}`);
    const pathname = parsedUrl.pathname;

    if (method === "OPTIONS") {
      sendJSON(res, 204, null);
      return;
    }

    const delayMs = Number(req.headers["x-mock-delay"] || 0);
    if (Number.isFinite(delayMs) && delayMs > 0 && delayMs <= 10_000) {
      await new Promise((r) => setTimeout(r, delayMs));
    }

    // Utility endpoints (never blocked by scenario headers)
    if (method === "GET" && pathname === "/health") {
      sendJSON(res, 200, { status: "ok", version: "1.0.0", timestamp: isoNow() });
      return;
    }

    if (method === "POST" && pathname === "/_mock/reset") {
      resetState();
      sendJSON(res, 200, { status: "reset", timestamp: isoNow() });
      return;
    }

    // Header-triggered scenario overrides (mirrors Postman mock server headers)
    if (handleForcedScenario(req, res)) {
      return;
    }

    try {
      // MARK: Auth endpoints
      if (method === "POST" && pathname === "/api/v1/auth/register") {
        const body = await readJSONBody(req);
        const username = (body.username || "").trim();
        const email = (body.email || "").trim().toLowerCase();
        const password = body.password || "";

        if (username.length < 3 || !email.includes("@") || password.length < 6) {
          sendError(res, 422, "validation_error", "Username (3+), valid email, and password (6+) are required.");
          return;
        }
        if (state.usersByUsername.has(username.toLowerCase()) || state.usersByEmail.has(email)) {
          sendError(res, 409, "conflict", "An account with that username or email already exists.");
          return;
        }

        const user = {
          id: `user-${crypto.randomUUID().slice(0, 8)}`,
          username,
          email,
          display_name: body.display_name || username,
          created_at: isoNow(),
        };
        const record = { user, password };
        state.usersByUsername.set(username.toLowerCase(), record);
        state.usersByEmail.set(email, record);

        const tokens = issueTokens(user);
        sendJSON(res, 201, { user, tokens });
        return;
      }

      if (method === "POST" && pathname === "/api/v1/auth/login") {
        const body = await readJSONBody(req);
        const identifier = (body.username || body.email || "").trim().toLowerCase();
        const password = body.password || "";

        if (!identifier || !password) {
          sendError(res, 422, "validation_error", "Username and password are required.");
          return;
        }

        const record = state.usersByUsername.get(identifier) || state.usersByEmail.get(identifier);
        if (!record || record.password !== password) {
          sendError(res, 401, "invalid_credentials", "Invalid username or password.");
          return;
        }

        const tokens = issueTokens(record.user);
        sendJSON(res, 200, { user: record.user, tokens });
        return;
      }

      if (method === "POST" && pathname === "/api/v1/auth/refresh") {
        const body = await readJSONBody(req);
        const refreshToken = (body.refresh_token || "").trim();
        const entry = state.refreshTokens.get(refreshToken);

        if (!entry) {
          sendError(res, 401, "invalid_refresh_token", "Refresh token is invalid or has been revoked.");
          return;
        }

        const user = findUserById(entry.userId);
        if (!user) {
          sendError(res, 401, "unauthorized", "User account no longer exists.");
          return;
        }

        // Rotate refresh token and revoke old access token
        state.refreshTokens.delete(refreshToken);
        state.accessTokens.delete(entry.accessToken);

        const tokens = issueTokens(user);
        sendJSON(res, 200, tokens);
        return;
      }

      if (method === "POST" && pathname === "/api/v1/auth/logout") {
        const session = authenticate(req, res);
        if (!session) return;

        const body = await readJSONBody(req);
        state.accessTokens.delete(session.token);
        if (body.refresh_token) {
          state.refreshTokens.delete(body.refresh_token);
        }
        sendJSON(res, 204, null);
        return;
      }

      if (method === "GET" && pathname === "/api/v1/auth/me") {
        const session = authenticate(req, res);
        if (!session) return;
        sendJSON(res, 200, session.user);
        return;
      }

      // MARK: Items endpoints
      if (method === "GET" && pathname === "/api/v1/items") {
        const session = authenticate(req, res);
        if (!session) return;

        const page = Math.max(1, Number(parsedUrl.searchParams.get("page") || 1));
        const perPage = Math.min(100, Math.max(1, Number(parsedUrl.searchParams.get("per_page") || 20)));
        const search = (parsedUrl.searchParams.get("search") || "").trim().toLowerCase();
        const favoritesOnly = parsedUrl.searchParams.get("favorites_only") === "true";

        let filtered = state.items;
        if (search) {
          filtered = filtered.filter(
            (item) =>
              item.title.toLowerCase().includes(search) ||
              item.subtitle.toLowerCase().includes(search) ||
              item.category.toLowerCase().includes(search)
          );
        }
        if (favoritesOnly) {
          filtered = filtered.filter((item) => item.is_favorite);
        }

        const total = filtered.length;
        const totalPages = total === 0 ? 0 : Math.ceil(total / perPage);
        const start = (page - 1) * perPage;
        const paginated = filtered.slice(start, start + perPage);

        sendJSON(res, 200, {
          items: paginated,
          page,
          per_page: perPage,
          total,
          total_pages: totalPages,
        });
        return;
      }

      if (method === "POST" && pathname === "/api/v1/items") {
        const session = authenticate(req, res);
        if (!session) return;

        const body = await readJSONBody(req);
        const title = (body.title || "").trim();
        if (!title) {
          sendError(res, 422, "validation_error", "Title is required.");
          return;
        }

        const item = {
          id: `item-${crypto.randomUUID().slice(0, 8)}`,
          title,
          subtitle: (body.subtitle || "").trim(),
          category: (body.category || "General").trim() || "General",
          is_favorite: Boolean(body.is_favorite),
          updated_at: isoNow(),
        };
        state.items.unshift(item);
        sendJSON(res, 201, item);
        return;
      }

      const favoriteMatch = pathname.match(/^\/api\/v1\/items\/([^/]+)\/favorite$/);
      if (method === "POST" && favoriteMatch) {
        const session = authenticate(req, res);
        if (!session) return;

        const id = decodeURIComponent(favoriteMatch[1]);
        const item = state.items.find((i) => i.id === id);
        if (!item) {
          sendError(res, 404, "not_found", `Item '${id}' was not found.`);
          return;
        }
        item.is_favorite = !item.is_favorite;
        item.updated_at = isoNow();
        sendJSON(res, 200, item);
        return;
      }

      const itemMatch = pathname.match(/^\/api\/v1\/items\/([^/]+)$/);
      if (itemMatch) {
        const session = authenticate(req, res);
        if (!session) return;

        const id = decodeURIComponent(itemMatch[1]);
        const index = state.items.findIndex((i) => i.id === id);
        if (index === -1) {
          sendError(res, 404, "not_found", `Item '${id}' was not found.`);
          return;
        }

        if (method === "GET") {
          sendJSON(res, 200, state.items[index]);
          return;
        }

        if (method === "PATCH") {
          const body = await readJSONBody(req);
          const item = state.items[index];
          if (typeof body.title === "string" && body.title.trim()) item.title = body.title.trim();
          if (typeof body.subtitle === "string") item.subtitle = body.subtitle.trim();
          if (typeof body.category === "string" && body.category.trim()) item.category = body.category.trim();
          if (typeof body.is_favorite === "boolean") item.is_favorite = body.is_favorite;
          item.updated_at = isoNow();
          sendJSON(res, 200, item);
          return;
        }

        if (method === "DELETE") {
          state.items.splice(index, 1);
          sendJSON(res, 204, null);
          return;
        }
      }

      sendError(res, 404, "not_found", `Route ${method} ${pathname} not found.`);
    } catch (err) {
      if (err instanceof Error && err.message === "Invalid JSON body") {
        sendError(res, 400, "bad_request", "Request body must be valid JSON.");
        return;
      }
      sendError(res, 500, "internal_error", "Unexpected error in mock server.");
    }
  });
}

// Start server when run directly
const isMain = process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (isMain) {
  const server = createMockServer();
  server.listen(PORT, HOST, () => {
    console.log(`HGSwift mock server running at http://${HOST}:${PORT}`);
    console.log("Demo credentials: demo / password123 (or demo@hgswift.dev)");
  });
}
