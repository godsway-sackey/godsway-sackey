import { createRemoteJWKSet, jwtVerify } from "jose";
import type { GsApiEnv, TokenVerifierFn, VerifiedPrincipal } from "./types.js";

const FIREBASE_JWKS_URL = new URL(
  "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com"
);

// Cached across warm requests inside the Cloudflare Worker isolate (0 KV reads).
const firebaseJwks = createRemoteJWKSet(FIREBASE_JWKS_URL, {
  cacheMaxAge: 3600_000,
  cooldownDuration: 30_000,
});

const accessJwksCache = new Map<string, ReturnType<typeof createRemoteJWKSet>>();

export class AuthError extends Error {
  readonly status: number;
  readonly code: string;

  constructor(status: number, code: string, message: string) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

export const defaultFirebaseTokenVerifier: TokenVerifierFn = async (
  token: string,
  expectedProjectId: string
): Promise<VerifiedPrincipal> => {
  const issuer = `https://securetoken.google.com/${expectedProjectId}`;
  const { payload } = await jwtVerify(token, firebaseJwks, {
    algorithms: ["RS256"],
    issuer,
    audience: expectedProjectId,
    clockTolerance: 30,
  });

  const uid = typeof payload.sub === "string" ? payload.sub.trim() : "";
  if (!uid || uid.length > 128) {
    throw new AuthError(401, "invalid_subject", "Firebase token missing valid sub claim.");
  }

  const email = typeof payload["email"] === "string" ? payload["email"] : null;
  const emailVerified = payload["email_verified"] === true;

  return {
    uid,
    email,
    emailVerified,
    claims: payload as Record<string, unknown>,
  };
};

export function extractBearerToken(request: Request): string | null {
  const header = request.headers.get("authorization") ?? "";
  if (!header.toLowerCase().startsWith("bearer ")) return null;
  const token = header.slice(7).trim();
  return token.length > 0 ? token : null;
}

export async function verifyBearerUser(
  request: Request,
  env: GsApiEnv,
  verifier: TokenVerifierFn = defaultFirebaseTokenVerifier
): Promise<VerifiedPrincipal> {
  const token = extractBearerToken(request);
  if (!token) {
    throw new AuthError(401, "missing_bearer_token", "Authorization Bearer token is required.");
  }
  const projectId = (env.FIREBASE_PROJECT_ID ?? "geesackey-2").trim();
  try {
    return await verifier(token, projectId);
  } catch (err) {
    if (err instanceof AuthError) throw err;
    throw new AuthError(401, "invalid_firebase_token", "Invalid or expired Firebase ID token.");
  }
}

async function verifyCloudflareAccessHeaderIfConfigured(
  request: Request,
  env: GsApiEnv
): Promise<void> {
  const aud = (env.CF_ACCESS_AUD ?? "").trim();
  const teamDomain = (env.CF_ACCESS_TEAM_DOMAIN ?? "").trim();
  if (!aud) return;

  if (!teamDomain) {
    throw new AuthError(
      403,
      "access_misconfigured",
      "CF_ACCESS_TEAM_DOMAIN must be set when CF_ACCESS_AUD is active."
    );
  }
  const assertion = (request.headers.get("cf-access-jwt-assertion") ?? "").trim();
  if (!assertion) {
    throw new AuthError(
      403,
      "missing_cf_access_assertion",
      "Cloudflare Access edge assertion is required for owner routes."
    );
  }
  const certsUrl = `https://${teamDomain}/cdn-cgi/access/certs`;
  let jwks = accessJwksCache.get(certsUrl);
  if (!jwks) {
    jwks = createRemoteJWKSet(new URL(certsUrl), { cacheMaxAge: 3600_000 });
    accessJwksCache.set(certsUrl, jwks);
  }
  try {
    await jwtVerify(assertion, jwks, {
      issuer: `https://${teamDomain}`,
      audience: aud,
    });
  } catch {
    throw new AuthError(
      403,
      "invalid_cf_access_assertion",
      "Cloudflare Access JWT assertion verification failed."
    );
  }
}

/**
 * Fail-closed owner authorization guard for `gs-console` `/v1/owner/*` routes.
 * Requires:
 * 1. `env.OWNER_UID` explicitly configured (fail-closed otherwise)
 * 2. Optional Cloudflare Access Zero Trust assertion when `CF_ACCESS_AUD` is configured
 * 3. Valid Firebase ID token matching `OWNER_UID`, `email_verified === true`, and `gs_owner === true`
 */
export async function requireOwner(
  request: Request,
  env: GsApiEnv,
  verifier: TokenVerifierFn = defaultFirebaseTokenVerifier
): Promise<VerifiedPrincipal> {
  const configuredOwnerUid = (env.OWNER_UID ?? "").trim();
  if (!configuredOwnerUid) {
    throw new AuthError(
      403,
      "owner_not_configured",
      "Owner console access is locked until OWNER_UID is configured."
    );
  }

  await verifyCloudflareAccessHeaderIfConfigured(request, env);
  const principal = await verifyBearerUser(request, env, verifier);

  const hasOwnerClaim = principal.claims["gs_owner"] === true;
  const emailMatches =
    !env.OWNER_EMAIL ||
    env.OWNER_EMAIL.trim() === "" ||
    (principal.email?.toLowerCase() === env.OWNER_EMAIL.trim().toLowerCase());

  if (
    principal.uid !== configuredOwnerUid ||
    !principal.emailVerified ||
    !hasOwnerClaim ||
    !emailMatches
  ) {
    throw new AuthError(
      403,
      "forbidden_not_owner",
      "Access denied: authenticated user is not the authorized platform owner."
    );
  }

  return principal;
}

