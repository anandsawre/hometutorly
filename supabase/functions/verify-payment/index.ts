// Home Tutorly — verify-payment Edge Function Entrypoint

import { loadRazorpayApiEnv, loadSupabaseEnv } from '../_shared/env.ts';
import { errorResponse } from '../_shared/http.ts';
import { logSecurityEvent } from '../_shared/logger.ts';
import { HttpRazorpayClient } from '../_shared/razorpay.ts';
import { createServiceRoleRepository, createSupabaseTokenVerifier } from '../_shared/supabase.ts';
import { handleVerifyPayment } from './handler.ts';

Deno.serve(async (req: Request): Promise<Response> => {
  try {
    const supabaseEnv = loadSupabaseEnv();
    const rzpEnv = loadRazorpayApiEnv();

    return await handleVerifyPayment(req, {
      verifyToken: createSupabaseTokenVerifier(supabaseEnv.supabaseUrl, supabaseEnv.supabaseAnonKey),
      repo: createServiceRoleRepository(supabaseEnv.supabaseUrl, supabaseEnv.supabaseServiceRoleKey),
      gateway: new HttpRazorpayClient({
        keyId: rzpEnv.razorpayKeyId,
        keySecret: rzpEnv.razorpayKeySecret,
      }),
      razorpayKeySecret: rzpEnv.razorpayKeySecret,
      serviceRoleKey: supabaseEnv.supabaseServiceRoleKey,
    });
  } catch (err) {
    logSecurityEvent('verify_payment_boot_error', 'error', {
      message: err instanceof Error ? err.message : 'Configuration error',
    });
    return errorResponse(500, 'CONFIGURATION_ERROR', 'Payment verification service is not configured');
  }
});
