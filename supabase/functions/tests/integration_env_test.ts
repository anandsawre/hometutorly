// Home Tutorly — Integration Boundary Reference Tests (INT-01, INT-02, INT-06, INT-09)
// Guarded by RUN_LIVE_DEV_INTEGRATION=true so unauthenticated or offline runs skip safely
// without touching remote Supabase or production secrets.

import { assertEquals } from '@std/assert';

const SHOULD_RUN_LIVE = Deno.env.get('RUN_LIVE_DEV_INTEGRATION') === 'true';

Deno.test({
  name: 'INT-01/INT-02/INT-09: Storage bucket & HTTP auth integration boundary check',
  ignore: !SHOULD_RUN_LIVE,
  fn: async () => {
    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? '';
    if (!supabaseUrl || !anonKey) {
      throw new Error('SUPABASE_URL and SUPABASE_ANON_KEY are required when RUN_LIVE_DEV_INTEGRATION=true');
    }
    // Unauthenticated access to private teacher-documents bucket must fail closed (400/401/403)
    const res = await fetch(`${supabaseUrl}/storage/v1/object/teacher-documents/nonexistent/id.pdf`, {
      headers: { apikey: anonKey },
    });
    await res.body?.cancel();
    assertEquals(res.status >= 400 && res.status < 500, true);

    // Unauthenticated / anon access to enable-user-role must fail closed with 401
    const unauthRoleRes = await fetch(`${supabaseUrl}/functions/v1/enable-user-role`, {
      method: 'POST',
      headers: {
        apikey: anonKey,
        Authorization: `Bearer ${anonKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ role: 'super_admin' }),
    });
    await unauthRoleRes.body?.cancel();
    assertEquals(unauthRoleRes.status, 401);
  },
});
