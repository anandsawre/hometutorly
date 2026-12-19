// Home Tutorly — Deno Unit Tests: Razorpay HMAC Crypto & Timing Safety

import { assertEquals } from '@std/assert';
import {
  computeHmacSha256Hex,
  constantTimeEqualBytes,
  verifyRazorpayCheckoutSignature,
  verifyRazorpayWebhookSignature,
} from '../_shared/razorpay.ts';

const TEST_WEBHOOK_SECRET = 'whsec_test_unit_only_not_real';
const TEST_KEY_SECRET = 'rzp_test_secret_unit_only';

Deno.test('verifyRazorpayWebhookSignature accepts exact raw bytes signature', async () => {
  const payload = JSON.stringify({ event: 'payment.captured', amount: 19900 });
  const rawBytes = new TextEncoder().encode(payload);
  const sig = await computeHmacSha256Hex(TEST_WEBHOOK_SECRET, rawBytes);

  assertEquals(await verifyRazorpayWebhookSignature(rawBytes, sig, TEST_WEBHOOK_SECRET), true);
  assertEquals(
    await verifyRazorpayWebhookSignature(rawBytes, sig.toUpperCase(), TEST_WEBHOOK_SECRET),
    true,
  );
});

Deno.test('verifyRazorpayWebhookSignature rejects modified body bytes', async () => {
  const original = new TextEncoder().encode('{"event":"payment.captured","amount":19900}');
  const tampered = new TextEncoder().encode('{"event":"payment.captured","amount":100}');
  const sig = await computeHmacSha256Hex(TEST_WEBHOOK_SECRET, original);

  assertEquals(await verifyRazorpayWebhookSignature(tampered, sig, TEST_WEBHOOK_SECRET), false);
});

Deno.test('verifyRazorpayWebhookSignature rejects missing, empty, or malformed signatures', async () => {
  const rawBytes = new TextEncoder().encode('{"event":"payment.captured"}');
  assertEquals(await verifyRazorpayWebhookSignature(rawBytes, null, TEST_WEBHOOK_SECRET), false);
  assertEquals(await verifyRazorpayWebhookSignature(rawBytes, '', TEST_WEBHOOK_SECRET), false);
  assertEquals(await verifyRazorpayWebhookSignature(rawBytes, 'not-hex', TEST_WEBHOOK_SECRET), false);
  assertEquals(
    await verifyRazorpayWebhookSignature(new Uint8Array(0), '0'.repeat(64), TEST_WEBHOOK_SECRET),
    false,
  );
});

Deno.test('verifyRazorpayCheckoutSignature verifies order_id|payment_id HMAC and rejects forgery', async () => {
  const msgBytes = new TextEncoder().encode('order_rzp_1|pay_rzp_1');
  const validSig = await computeHmacSha256Hex(TEST_KEY_SECRET, msgBytes);

  assertEquals(
    await verifyRazorpayCheckoutSignature('order_rzp_1', 'pay_rzp_1', validSig, TEST_KEY_SECRET),
    true,
  );
  assertEquals(
    await verifyRazorpayCheckoutSignature('order_rzp_1', 'pay_rzp_other', validSig, TEST_KEY_SECRET),
    false,
  );
});

Deno.test('constantTimeEqualBytes returns true only for equal length and identical bytes', () => {
  assertEquals(constantTimeEqualBytes(new Uint8Array([1, 2, 3]), new Uint8Array([1, 2, 3])), true);
  assertEquals(constantTimeEqualBytes(new Uint8Array([1, 2, 3]), new Uint8Array([1, 2, 4])), false);
  assertEquals(constantTimeEqualBytes(new Uint8Array([1, 2]), new Uint8Array([1, 2, 3])), false);
});
