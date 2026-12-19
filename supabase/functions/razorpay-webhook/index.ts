// Home Tutorly — razorpay-webhook Edge Function Entrypoint

import { loadRazorpayWebhookEnv, loadSupabaseEnv } from '../_shared/env.ts';
import { errorResponse } from '../_shared/http.ts';
import { logSecurityEvent } from '../_shared/logger.ts';
import { createServiceRoleRepository } from '../_shared/supabase.ts';
import { handleRazorpayWebhook } from './handler.ts';

Deno.serve(async (req: Request): Promise<Response> => {
  try {
    const supabaseEnv = loadSupabaseEnv();
    const webhookEnv = loadRazorpayWebhookEnv();

    return await handleRazorpayWebhook(req, {
      repo: createServiceRoleRepository(supabaseEnv.supabaseUrl, supabaseEnv.supabaseServiceRoleKey),
      webhookSecret: webhookEnv.razorpayWebhookSecret,
    });
  } catch (err) {
    logSecurityEvent('razorpay_webhook_boot_error', 'error', {
      message: err instanceof Error ? err.message : 'Configuration error',
    });
    return errorResponse(500, 'CONFIGURATION_ERROR', 'Webhook processor is not configured');
  }
});
