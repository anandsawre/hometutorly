// Home Tutorly — Structured Non-Secret Security Logger

const SENSITIVE_KEY_PATTERN =
  /secret|password|token|authorization|signature|key_secret|service_role|apikey|api_key|bearer|phone|email|address/i;

export type LogLevel = 'info' | 'warn' | 'error';

export type LogSink = (entry: string) => void;

export function sanitizeLogValue(value: unknown, depth = 0): unknown {
  if (depth > 4 || value === null || value === undefined) {
    return value ?? null;
  }
  if (typeof value === 'string') {
    return value.length > 256 ? `${value.slice(0, 256)}...` : value;
  }
  if (typeof value === 'number' || typeof value === 'boolean') {
    return value;
  }
  if (Array.isArray(value)) {
    return value.slice(0, 20).map((item) => sanitizeLogValue(item, depth + 1));
  }
  if (typeof value === 'object') {
    const out: Record<string, unknown> = {};
    for (const [k, v] of Object.entries(value as Record<string, unknown>)) {
      out[k] = SENSITIVE_KEY_PATTERN.test(k) ? '[REDACTED]' : sanitizeLogValue(v, depth + 1);
    }
    return out;
  }
  return String(value);
}

export function logSecurityEvent(
  event: string,
  level: LogLevel,
  details: Record<string, unknown> = {},
  sink: LogSink = (line) => console.log(line),
): void {
  const payload = {
    timestamp: new Date().toISOString(),
    level,
    event,
    details: sanitizeLogValue(details),
  };
  sink(JSON.stringify(payload));
}
