// Home Tutorly — Health Check Edge Function (Deno)
// Demonstrates the standard Edge Function structure without business logic.

Deno.serve((_req: Request) => {
  return new Response(
    JSON.stringify({
      status: 'ok',
      service: 'hometutorly-edge-functions',
      timestamp: new Date().toISOString(),
    }),
    {
      headers: { 'Content-Type': 'application/json' },
      status: 200,
    },
  );
});
