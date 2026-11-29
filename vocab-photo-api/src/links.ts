import type { Env } from "./env";
import type { RouteDefinition } from "./routing";

/**
 * The app-link files (clone-shared-collection ADR-0005, AC-04): what the phone checks before it
 * opens a shared page's https link in the app instead of the browser. Public, cacheable, and
 * built from the vars in wrangler.jsonc so a new signing key needs no code change.
 */

/** The Android application id (android/app/build.gradle.kts). */
export const ANDROID_PACKAGE = "com.unique.androidvocabularyapp";

/** The page's "Open in the mobile app" link of the app's own scheme (ADR-0005). */
export function appLink(sessionId: string): string {
  return `vocabapp://open/s/${encodeURIComponent(sessionId)}`;
}

/**
 * The same link as an Android `intent://` URL: Chrome opens the app, or goes to the page itself
 * when no app answers (`S.browser_fallback_url`).
 */
export function androidIntentLink(sessionId: string, pageUrl: string): string {
  return (
    `intent://open/s/${encodeURIComponent(sessionId)}#Intent;scheme=vocabapp;package=${ANDROID_PACKAGE};` +
    `S.browser_fallback_url=${encodeURIComponent(pageUrl)};end`
  );
}

function json(body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status: 200,
    headers: { "content-type": "application/json", "cache-control": "public, max-age=3600" },
  });
}

function assetLinks({ env }: { env: Env }): Promise<Response> {
  const fingerprints = (env.ANDROID_CERT_FINGERPRINTS ?? "")
    .split(",")
    .map((f) => f.trim())
    .filter((f) => f !== "");
  return Promise.resolve(
    json([
      {
        relation: ["delegate_permission/common.handle_all_urls"],
        target: { namespace: "android_app", package_name: ANDROID_PACKAGE, sha256_cert_fingerprints: fingerprints },
      },
    ])
  );
}

function appleAppSiteAssociation({ env }: { env: Env }): Promise<Response> {
  return Promise.resolve(
    json({ applinks: { details: [{ appIDs: [env.APPLE_APP_ID ?? ""], components: [{ "/": "/s/*" }] }] } })
  );
}

export const linkRoutes: RouteDefinition[] = [
  { method: "GET", pattern: /^\/\.well-known\/assetlinks\.json$/, public: true, handler: assetLinks },
  { method: "GET", pattern: /^\/\.well-known\/apple-app-site-association$/, public: true, handler: appleAppSiteAssociation },
];
