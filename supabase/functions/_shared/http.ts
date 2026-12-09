export const corsHeaders = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers":
    "authorization, x-client-info, apikey, content-type",
  "access-control-allow-methods": "POST, OPTIONS",
};

export function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "content-type": "application/json" },
  });
}

export class HttpError extends Error {
  constructor(
    public readonly status: number,
    public readonly code: string,
    message = code,
  ) {
    super(message);
    this.name = "HttpError";
  }
}

export function errorResponse(error: unknown, requestId: string): Response {
  if (error instanceof HttpError) {
    console.error("http_error", {
      requestId,
      status: error.status,
      code: error.code,
    });
    return json({
      error: error.code,
      message: error.message,
      request_id: requestId,
    }, error.status);
  }
  console.error("unhandled", {
    requestId,
    error: error instanceof Error ? error.message : "unknown",
  });
  return json(
    {
      error: "internal",
      message: "Terjadi kesalahan. Coba lagi.",
      request_id: requestId,
    },
    500,
  );
}
