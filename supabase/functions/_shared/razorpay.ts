// Home Tutorly — Razorpay Crypto Verification & Gateway HTTP Client
// Never embeds credentials; receives keys from validated runtime environment.

import type {
  RazorpayOrderEntity,
  RazorpayPaymentEntity,
  RazorpayRefundEntity,
} from './types.ts';

const HEX_64_REGEX = /^[0-9a-f]{64}$/i;

function hexToBytes(hex: string): Uint8Array | null {
  if (!HEX_64_REGEX.test(hex)) {
    return null;
  }
  const bytes = new Uint8Array(32);
  for (let i = 0; i < 32; i++) {
    bytes[i] = parseInt(hex.slice(i * 2, i * 2 + 2), 16);
  }
  return bytes;
}

export function constantTimeEqualBytes(a: Uint8Array, b: Uint8Array): boolean {
  if (a.length !== b.length) {
    return false;
  }
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff === 0;
}

export async function computeHmacSha256Bytes(
  secret: string,
  payloadBytes: Uint8Array,
): Promise<Uint8Array> {
  const encoder = new TextEncoder();
  const key = await crypto.subtle.importKey(
    'raw',
    encoder.encode(secret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  // Copy into a fresh ArrayBuffer-backed view so TypeScript strict BufferSource checks pass cleanly.
  const copy = new Uint8Array(payloadBytes.byteLength);
  copy.set(payloadBytes);
  const sigBuffer = await crypto.subtle.sign('HMAC', key, copy);
  return new Uint8Array(sigBuffer);
}

export async function computeHmacSha256Hex(
  secret: string,
  payloadBytes: Uint8Array,
): Promise<string> {
  const bytes = await computeHmacSha256Bytes(secret, payloadBytes);
  return Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
}

export async function verifyRazorpayWebhookSignature(
  rawBodyBytes: Uint8Array,
  signatureHeader: string | null,
  webhookSecret: string,
): Promise<boolean> {
  if (!signatureHeader || !webhookSecret || rawBodyBytes.byteLength === 0) {
    return false;
  }
  const providedBytes = hexToBytes(signatureHeader.trim());
  if (!providedBytes) {
    return false;
  }
  const expectedBytes = await computeHmacSha256Bytes(webhookSecret, rawBodyBytes);
  return constantTimeEqualBytes(providedBytes, expectedBytes);
}

export async function verifyRazorpayCheckoutSignature(
  gatewayOrderId: string,
  gatewayPaymentId: string,
  signatureHex: string,
  keySecret: string,
): Promise<boolean> {
  if (!gatewayOrderId || !gatewayPaymentId || !signatureHex || !keySecret) {
    return false;
  }
  const providedBytes = hexToBytes(signatureHex.trim());
  if (!providedBytes) {
    return false;
  }
  const messageBytes = new TextEncoder().encode(`${gatewayOrderId}|${gatewayPaymentId}`);
  const expectedBytes = await computeHmacSha256Bytes(keySecret, messageBytes);
  return constantTimeEqualBytes(providedBytes, expectedBytes);
}

export interface CreateGatewayOrderInput {
  amountMinor: number;
  currency: 'INR';
  receipt: string;
  notes: Record<string, string>;
}

export interface CreateGatewayRefundInput {
  gatewayPaymentId: string;
  amountMinor: number;
  notes: Record<string, string>;
}

export interface RazorpayGateway {
  createOrder(input: CreateGatewayOrderInput): Promise<RazorpayOrderEntity>;
  fetchOrdersByReceipt(receipt: string): Promise<RazorpayOrderEntity[]>;
  fetchOrderPayments(gatewayOrderId: string): Promise<RazorpayPaymentEntity[]>;
  fetchPaymentById(gatewayPaymentId: string): Promise<RazorpayPaymentEntity>;
  createRefund(input: CreateGatewayRefundInput): Promise<RazorpayRefundEntity>;
}

export class GatewayHttpError extends Error {
  readonly status: number;
  readonly code: string;

  constructor(status: number, code: string, message: string) {
    super(message);
    this.name = 'GatewayHttpError';
    this.status = status;
    this.code = code;
  }
}

export interface HttpRazorpayClientOptions {
  keyId: string;
  keySecret: string;
  baseUrl?: string;
  timeoutMs?: number;
  maxGetRetries?: number;
  fetchFn?: typeof fetch;
  sleepFn?: (ms: number) => Promise<void>;
}

const TRANSIENT_HTTP_STATUS = new Set([429, 500, 502, 503, 504]);

export class HttpRazorpayClient implements RazorpayGateway {
  private readonly authHeader: string;
  private readonly baseUrl: string;
  private readonly timeoutMs: number;
  private readonly maxGetRetries: number;
  private readonly fetchFn: typeof fetch;
  private readonly sleepFn: (ms: number) => Promise<void>;

  constructor(options: HttpRazorpayClientOptions) {
    this.authHeader = `Basic ${btoa(`${options.keyId}:${options.keySecret}`)}`;
    this.baseUrl = (options.baseUrl ?? 'https://api.razorpay.com/v1').replace(/\/+$/, '');
    this.timeoutMs = options.timeoutMs ?? 10_000;
    this.maxGetRetries = options.maxGetRetries ?? 2;
    this.fetchFn = options.fetchFn ?? fetch;
    this.sleepFn =
      options.sleepFn ?? ((ms: number) => new Promise((resolve) => setTimeout(resolve, ms)));
  }

  private async requestJson<T>(
    method: 'GET' | 'POST',
    path: string,
    body?: Record<string, unknown>,
    retriesRemaining = 0,
  ): Promise<T> {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), this.timeoutMs);

    try {
      const res = await this.fetchFn(`${this.baseUrl}${path}`, {
        method,
        headers: {
          Authorization: this.authHeader,
          'Content-Type': 'application/json',
        },
        body: body ? JSON.stringify(body) : undefined,
        signal: controller.signal,
      });

      const text = await res.text();
      let parsed: unknown = null;
      if (text) {
        try {
          parsed = JSON.parse(text);
        } catch {
          parsed = null;
        }
      }

      if (!res.ok) {
        if (method === 'GET' && retriesRemaining > 0 && TRANSIENT_HTTP_STATUS.has(res.status)) {
          const attemptNum = this.maxGetRetries - retriesRemaining + 1;
          await this.sleepFn(150 * attemptNum);
          return this.requestJson<T>(method, path, body, retriesRemaining - 1);
        }

        const errObj =
          parsed && typeof parsed === 'object'
            ? (parsed as { error?: { code?: string; description?: string } }).error
            : undefined;
        throw new GatewayHttpError(
          res.status,
          errObj?.code ?? `RAZORPAY_HTTP_${res.status}`,
          errObj?.description ?? `Razorpay API returned HTTP ${res.status}`,
        );
      }

      if (!parsed || typeof parsed !== 'object') {
        throw new GatewayHttpError(502, 'RAZORPAY_INVALID_RESPONSE', 'Invalid JSON from Razorpay');
      }

      return parsed as T;
    } catch (err) {
      if (err instanceof GatewayHttpError) {
        throw err;
      }
      if (method === 'GET' && retriesRemaining > 0) {
        const attemptNum = this.maxGetRetries - retriesRemaining + 1;
        await this.sleepFn(150 * attemptNum);
        return this.requestJson<T>(method, path, body, retriesRemaining - 1);
      }
      throw new GatewayHttpError(
        504,
        'RAZORPAY_NETWORK_OR_TIMEOUT',
        err instanceof Error ? err.message : 'Razorpay network failure',
      );
    } finally {
      clearTimeout(timer);
    }
  }

  async createOrder(input: CreateGatewayOrderInput): Promise<RazorpayOrderEntity> {
    return await this.requestJson<RazorpayOrderEntity>(
      'POST',
      '/orders',
      {
        amount: input.amountMinor,
        currency: input.currency,
        receipt: input.receipt,
        notes: input.notes,
      },
      0,
    );
  }

  async fetchOrdersByReceipt(receipt: string): Promise<RazorpayOrderEntity[]> {
    const res = await this.requestJson<{ items?: RazorpayOrderEntity[] }>(
      'GET',
      `/orders?receipt=${encodeURIComponent(receipt)}`,
      undefined,
      this.maxGetRetries,
    );
    return Array.isArray(res.items) ? res.items : [];
  }

  async fetchOrderPayments(gatewayOrderId: string): Promise<RazorpayPaymentEntity[]> {
    const res = await this.requestJson<{ items?: RazorpayPaymentEntity[] }>(
      'GET',
      `/orders/${encodeURIComponent(gatewayOrderId)}/payments`,
      undefined,
      this.maxGetRetries,
    );
    return Array.isArray(res.items) ? res.items : [];
  }

  async fetchPaymentById(gatewayPaymentId: string): Promise<RazorpayPaymentEntity> {
    return await this.requestJson<RazorpayPaymentEntity>(
      'GET',
      `/payments/${encodeURIComponent(gatewayPaymentId)}`,
      undefined,
      this.maxGetRetries,
    );
  }

  async createRefund(input: CreateGatewayRefundInput): Promise<RazorpayRefundEntity> {
    return await this.requestJson<RazorpayRefundEntity>(
      'POST',
      `/payments/${encodeURIComponent(input.gatewayPaymentId)}/refund`,
      {
        amount: input.amountMinor,
        notes: input.notes,
      },
      0,
    );
  }
}
