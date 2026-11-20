/**
 * Reads a request body as UTF-8 text within a byte limit (words-from-pdf review-8): null when
 * the declared `content-length` is over the limit (nothing is read) or when the stream passes
 * the limit (reading stops there and the rest is cancelled).
 */
export async function readBodyWithin(
  request: { headers: Headers; body: ReadableStream<Uint8Array> | null },
  limit: number
): Promise<string | null> {
  const declared = Number(request.headers.get("content-length"));
  if (Number.isFinite(declared) && declared > limit) return null;
  if (!request.body) return "";
  const reader = request.body.getReader();
  const chunks: Uint8Array[] = [];
  let total = 0;
  for (;;) {
    const { done, value } = await reader.read();
    if (done) break;
    total += value.byteLength;
    if (total > limit) {
      await reader.cancel().catch(() => {});
      return null;
    }
    chunks.push(value);
  }
  const bytes = new Uint8Array(total);
  let offset = 0;
  for (const chunk of chunks) {
    bytes.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return new TextDecoder().decode(bytes);
}
