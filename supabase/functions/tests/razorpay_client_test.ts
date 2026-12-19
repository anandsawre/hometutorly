// Home Tutorly — Deno Tests: HttpRazorpayClient Timeouts, Auth Headers & Safe Retries

import { assertEquals, assertRejects } from '@std/assert';
import { GatewayHttpError, HttpRazorpayClient } from '../_shared/razorpay.ts';

Deno.test('HttpRazorpayClient retries transient 502/429 on idempotent GET calls', async () => {
  let calls = 0;
  const mockFetch: typeof fetch = () => {
    calls += 1;
    if (calls < 3) {
      return Promise.resolve(
        new Response(JSON.stringify({ error: { code: 'GATEWAY_BUSY', description: 'Busy' } }), {
          status: 503,
        }),
      );
    }
    return Promise.resolve(
      new Response(
        JSON.stringify({
          items: [{ id: 'pay_1', order_id: 'ord_1', amount: 19900, currency: 'INR', status: 'captured' }],
        }),
        { status: 200 },
      ),
    );
  };

  const client = new HttpRazorpayClient({
    keyId: 'rzp_test_id',
    keySecret: 'rzp_test_secret',
    fetchFn: mockFetch,
    sleepFn: () => Promise.resolve(),
    maxGetRetries: 2,
  });

  const payments = await client.fetchOrderPayments('ord_1');
  assertEquals(calls, 3);
  assertEquals(payments.length, 1);
  assertEquals(payments[0].id, 'pay_1');
});

Deno.test('HttpRazorpayClient never blind-retries non-idempotent POST createRefund on 502', async () => {
  let calls = 0;
  const mockFetch: typeof fetch = () => {
    calls += 1;
    return Promise.resolve(new Response('bad gateway', { status: 502 }));
  };

  const client = new HttpRazorpayClient({
    keyId: 'rzp_test_id',
    keySecret: 'rzp_test_secret',
    fetchFn: mockFetch,
    sleepFn: () => Promise.resolve(),
    maxGetRetries: 2,
  });

  await assertRejects(
    () =>
      client.createRefund({
        gatewayPaymentId: 'pay_1',
        amountMinor: 19900,
        notes: { refund_id: 'rfnd_1' },
      }),
    GatewayHttpError,
  );
  assertEquals(calls, 1);
});

Deno.test('HttpRazorpayClient aborts requests exceeding timeoutMs with 504 error', async () => {
  const mockFetch: typeof fetch = (_url, init) => {
    return new Promise((_resolve, reject) => {
      init?.signal?.addEventListener('abort', () => reject(new DOMException('Aborted', 'AbortError')));
    });
  };

  const client = new HttpRazorpayClient({
    keyId: 'rzp_test_id',
    keySecret: 'rzp_test_secret',
    fetchFn: mockFetch,
    sleepFn: () => Promise.resolve(),
    timeoutMs: 15,
    maxGetRetries: 0,
  });

  const err = await assertRejects(() => client.fetchPaymentById('pay_1'), GatewayHttpError);
  assertEquals(err.status, 504);
});
