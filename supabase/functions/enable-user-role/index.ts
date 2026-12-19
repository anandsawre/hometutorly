// Home Tutorly — enable-user-role Edge Function Entrypoint

import { loadSupabaseEnv } from '../_shared/env.ts';
import { errorResponse } from '../_shared/http.ts';
import { logSecurityEvent } from '../_shared/logger.ts';
import {
  createRoleProvisioningRepository,
  createSupabaseTokenVerifier,
} from '../_shared/supabase.ts';
import { handleEnableUserRole } from './handler.ts';

Deno.serve(async (req: Request): Promise<Response> => {
  try {
    const supabaseEnv = loadSupabaseEnv();

    return await handleEnableUserRole(req, {
      verifyToken: createSupabaseTokenVerifier(
        supabaseEnv.supabaseUrl,
        supabaseEnv.supabaseAnonKey,
      ),
      repo: createRoleProvisioningRepository(
        supabaseEnv.supabaseUrl,
        supabaseEnv.supabaseServiceRoleKey,
      ),
    });
  } catch (err) {
    logSecurityEvent('enable_user_role_boot_error', 'error', {
      message: err instanceof Error ? err.message : 'Configuration error',
    });
    return errorResponse(500, 'CONFIGURATION_ERROR', 'Role provisioning service is not configured');
  }
});
