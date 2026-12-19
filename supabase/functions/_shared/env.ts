// Home Tutorly — Explicit Edge Function Environment Validation
// Never hardcodes or prints secret values.

export interface SupabaseEnv {
  supabaseUrl: string;
  supabaseAnonKey: string;
  supabaseServiceRoleKey: string;
}

export interface RazorpayApiEnv {
  razorpayKeyId: string;
  razorpayKeySecret: string;
}

export interface RazorpayWebhookEnv {
  razorpayWebhookSecret: string;
}

export type EnvReader = (key: string) => string | undefined;

const defaultEnvReader: EnvReader = (key: string): string | undefined => {
  const denoGlobal = (globalThis as { Deno?: { env?: { get(k: string): string | undefined } } }).Deno;
  return denoGlobal?.env?.get(key);
};

export function requireEnv(key: string, readEnv: EnvReader = defaultEnvReader): string {
  const value = readEnv(key)?.trim();
  if (!value) {
    throw new Error(`Missing required environment variable: ${key}`);
  }
  return value;
}

export function loadSupabaseEnv(readEnv: EnvReader = defaultEnvReader): SupabaseEnv {
  return {
    supabaseUrl: requireEnv('SUPABASE_URL', readEnv),
    supabaseAnonKey: requireEnv('SUPABASE_ANON_KEY', readEnv),
    supabaseServiceRoleKey: requireEnv('SUPABASE_SERVICE_ROLE_KEY', readEnv),
  };
}

export function loadRazorpayApiEnv(readEnv: EnvReader = defaultEnvReader): RazorpayApiEnv {
  return {
    razorpayKeyId: requireEnv('RAZORPAY_KEY_ID', readEnv),
    razorpayKeySecret: requireEnv('RAZORPAY_KEY_SECRET', readEnv),
  };
}

export function loadRazorpayWebhookEnv(readEnv: EnvReader = defaultEnvReader): RazorpayWebhookEnv {
  return {
    razorpayWebhookSecret: requireEnv('RAZORPAY_WEBHOOK_SECRET', readEnv),
  };
}
