const ALLOWED_EXACT_ORIGINS: ReadonlySet<string> = new Set([
  "https://godsway-sackey.org",
  "https://www.godsway-sackey.org",
  "https://church.godsway-sackey.org",
  "https://store.godsway-sackey.org",
  "https://qualicode.godsway-sackey.org",
  "https://extract.godsway-sackey.org",
  "https://emr.godsway-sackey.org",
  "https://wealth.godsway-sackey.org",
  "https://console.godsway-sackey.org",
  "https://apps.godsway-sackey.org",
  "https://apps-godsway-sackey.pages.dev",
  "https://gs-church.pages.dev",
  "https://gs-store.pages.dev",
  "https://gs-qualicode.pages.dev",
  "https://gs-extract.pages.dev",
  "https://gs-emr.pages.dev",
  "https://gs-wealth.pages.dev",
  "https://gs-console.pages.dev",
]);

const PAGES_PREVIEW_REGEX =
  /^https:\/\/[a-z0-9-]+\.gs-(church|store|qualicode|extract|emr|wealth|console)\.pages\.dev$/;
const LOCAL_DEV_REGEX = /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/;

export function isAllowedOrigin(origin: string | null): boolean {
  if (!origin) return false;
  if (ALLOWED_EXACT_ORIGINS.has(origin)) return true;
  if (PAGES_PREVIEW_REGEX.test(origin)) return true;
  if (LOCAL_DEV_REGEX.test(origin)) return true;
  return false;
}

export function buildCorsHeaders(origin: string | null): Record<string, string> {
  const base: Record<string, string> = {
    "Vary": "Origin",
    "X-Content-Type-Options": "nosniff",
    "X-Frame-Options": "DENY",
    "Referrer-Policy": "strict-origin-when-cross-origin",
    "Cache-Control": "no-store",
  };
  if (origin && isAllowedOrigin(origin)) {
    base["Access-Control-Allow-Origin"] = origin;
    base["Access-Control-Allow-Methods"] = "GET, POST, PATCH, PUT, OPTIONS";
    base["Access-Control-Allow-Headers"] =
      "Authorization, Content-Type, Idempotency-Key, Cf-Access-Jwt-Assertion";
    base["Access-Control-Expose-Headers"] =
      "X-GS-Quota-Warning, X-GS-Request-Id";
    base["Access-Control-Max-Age"] = "86400";
  }
  return base;
}

export function jsonResponse(
  status: number,
  body: Record<string, unknown>,
  origin: string | null,
  extraHeaders?: Record<string, string>
): Response {
  const headers: Record<string, string> = {
    ...buildCorsHeaders(origin),
    "Content-Type": "application/json; charset=utf-8",
    ...(extraHeaders ?? {}),
  };
  return new Response(JSON.stringify(body), { status, headers });
}

