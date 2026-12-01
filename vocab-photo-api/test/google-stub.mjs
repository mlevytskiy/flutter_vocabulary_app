// A local stand-in for Google's tokeninfo endpoint (account-login). It answers
// `GET /?id_token=...`, chosen by the token:
//   "STUB:<sub>:<email>:<name>"   -> a valid token for the test web client
//   "STUB-AUD:<sub>:<email>"      -> valid, but for another client id
//   "STUB-UNVERIFIED:<sub>:<email>" -> email not verified
//   anything else                 -> 400, as Google answers a bad token
import { createServer } from "node:http";

export function startGoogleStub() {
  const server = createServer((req, res) => {
    const token = new URL(req.url, "http://stub").searchParams.get("id_token") ?? "";
    const [kind, sub, email, name] = token.split(":");
    if (!["STUB", "STUB-AUD", "STUB-UNVERIFIED"].includes(kind) || !sub || !email) {
      res.writeHead(400, { "content-type": "application/json" });
      return res.end(JSON.stringify({ error: "invalid_token" }));
    }
    res.writeHead(200, { "content-type": "application/json" });
    res.end(
      JSON.stringify({
        iss: "https://accounts.google.com",
        aud: kind === "STUB-AUD" ? "someone-else" : "test-web-client",
        sub,
        email,
        email_verified: kind === "STUB-UNVERIFIED" ? "false" : "true",
        name: name ?? "",
        exp: String(Math.floor(Date.now() / 1000) + 3600),
      }),
    );
  });
  return new Promise((resolve) => {
    server.listen(0, "127.0.0.1", () => {
      const { port } = server.address();
      resolve({ url: `http://127.0.0.1:${port}/`, close: () => server.close() });
    });
  });
}
