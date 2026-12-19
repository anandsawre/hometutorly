// Home Tutorly — Deno Tests: verify-payment Ownership, Forgery Defense & Reconciliation

import { assertEquals } from '@std/assert';
import { computeHmacSha256Hex } from '../_shared/razorpay.ts';
import { handleVerifyPayment } from '../verify-payment/handler.ts';
import {
  createStaticTokenVerifier,
  InMemoryPaymentRepo,
  MockRazorpayGateway,
} from './_mock_backend.ts';

const TEACHER_ID = '33333333-3333-3333-3333-333333333333';
const OTHER_ID = '44444444-4444-4444-4444-444444444444';
const PARENT_ID = '11111111-1111-1111-1111-111111111111';
const MATCH_ID = 'bbbb1111-1111-1111-1111-111111111111';
const ORDER_ID = 'dddd1111-1111-1111-1111-111111111111';
const KEY_SECRET = 'rzp_key_secret_test';
const SERVICE_KEY = 'service_role_secret_test';

function seedRepoAndGateway(repo: InMemoryPaymentRepo) {
  repo.profiles.set(TEACHER_ID, { id: TEACHER_ID, status: 'active' });
  repo.profiles.set(OTHER_ID, { id: OTHER_ID, status: 'active' });
  repo.matches.set(MATCH_ID, {
    id: MATCH_ID,
    parent_id: PARENT_ID,
    teacher_id: TEACHER_ID,
    status: 'parent_interested',
  });
  repo.orders.push({
    id: ORDER_ID,
    user_id: TEACHER_ID,
    match_id: MATCH_ID,
    purpose: 'contact_unlock',
    client_idempotency_key: 'idem-verify-1',
    amount_minor: 19900,
    currency: 'INR',
    gateway: 'razorpay',
    gateway_order_id: 'order_rzp_1',
    status: 'created',
    expires_at: '2026-12-19T12:00:00.000Z',
    created_at: '2026-12-19T11:00:00.000Z',
    updated_at: '2026-12-19T11:00:00.000Z',
  });
}

function makeVerifyReq(body: Record<string, unknown>, token = 'tok_teacher'): Request {
  return new Request('https://edge.local/verify-payment', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${token}`,
    },
    body: JSON.stringify(body),
  });
}

Deno.test('verify-payment denies incorrect order ownership (403) and invalid checkout signature (400)', async () => {
  const repo = new InMemoryPaymentRepo();
  seedRepoAndGateway(repo);
  const gateway = new MockRazorpayGateway();
  const deps = {
    verifyToken: createStaticTokenVerifier({ tok_teacher: TEACHER_ID, tok_other: OTHER_ID }),
    repo,
    gateway,
    razorpayKeySecret: KEY_SECRET,
    serviceRoleKey: SERVICE_KEY,
  };

  const wrongOwner = await handleVerifyPayment(makeVerifyReq({ order_id: ORDER_ID }, 'tok_other'), deps);
  assertEquals(wrongOwner.status, 403);

  const badSig = await handleVerifyPayment(
    makeVerifyReq({
      order_id: ORDER_ID,
      gateway_order_id: 'order_rzp_1',
      gateway_payment_id: 'pay_1',
      gateway_signature: 'f'.repeat(64),
    }),
    deps,
  );
  assertEquals(badSig.status, 400);
  assertEquals(repo.teacherUnlocks.size, 0);

  const invalidUuidRes = await handleVerifyPayment(
    makeVerifyReq({ order_id: 'not-a-uuid' }),
    deps,
  );
  assertEquals(invalidUuidRes.status, 400);

  const missingOrderRes = await handleVerifyPayment(
    makeVerifyReq({ order_id: '00000000-0000-4000-8000-000000000999' }),
    deps,
  );
  assertEquals(missingOrderRes.status, 404);
});

Deno.test('verify-payment maps gateway timeout/5xx to 502/504 without modifying DB', async () => {
  const repo = new InMemoryPaymentRepo();
  seedRepoAndGateway(repo);
  const gateway = new MockRazorpayGateway();
  gateway.failFetchOrderPaymentsError = new Error('gateway timeout');

  const res = await handleVerifyPayment(makeVerifyReq({ order_id: ORDER_ID }), {
    verifyToken: createStaticTokenVerifier({ tok_teacher: TEACHER_ID }),
    repo,
    gateway,
    razorpayKeySecret: KEY_SECRET,
    serviceRoleKey: SERVICE_KEY,
  });
  assertEquals(res.status >= 500, true);
  assertEquals(repo.orders[0].status, 'created');
  assertEquals(repo.teacherUnlocks.size, 0);
});

Deno.test('verify-payment NEVER unlocks on frontend signature alone when gateway status is authorized/failed', async () => {
  const repo = new InMemoryPaymentRepo();
  seedRepoAndGateway(repo);
  const gateway = new MockRazorpayGateway();
  gateway.paymentsByOrder.set('order_rzp_1', [
    { id: 'pay_auth_only', order_id: 'order_rzp_1', amount: 19900, currency: 'INR', status: 'authorized' },
  ]);

  const sig = await computeHmacSha256Hex(KEY_SECRET, new TextEncoder().encode('order_rzp_1|pay_auth_only'));
  const res = await handleVerifyPayment(
    makeVerifyReq({
      order_id: ORDER_ID,
      gateway_order_id: 'order_rzp_1',
      gateway_payment_id: 'pay_auth_only',
      gateway_signature: sig,
    }),
    {
      verifyToken: createStaticTokenVerifier({ tok_teacher: TEACHER_ID }),
      repo,
      gateway,
      razorpayKeySecret: KEY_SECRET,
      serviceRoleKey: SERVICE_KEY,
      now: () => new Date('2026-12-19T11:05:00.000Z'),
    },
  );

  assertEquals(res.status, 200);
  const json = await res.json();
  assertEquals(json.status, 'created');
  assertEquals(json.unlocked, false);
  assertEquals(repo.teacherUnlocks.size, 0);
});

Deno.test('verify-payment reconciles captured Razorpay payment deterministically via reconcile:<pay_id>', async () => {
  const repo = new InMemoryPaymentRepo();
  seedRepoAndGateway(repo);
  const gateway = new MockRazorpayGateway();
  gateway.paymentsByOrder.set('order_rzp_1', [
    { id: 'pay_captured_1', order_id: 'order_rzp_1', amount: 19900, currency: 'INR', status: 'captured' },
  ]);

  const res = await handleVerifyPayment(makeVerifyReq({ order_id: ORDER_ID }), {
    verifyToken: createStaticTokenVerifier({ tok_teacher: TEACHER_ID }),
    repo,
    gateway,
    razorpayKeySecret: KEY_SECRET,
    serviceRoleKey: SERVICE_KEY,
  });

  assertEquals(res.status, 200);
  const json = await res.json();
  assertEquals(json.status, 'captured');
  assertEquals(json.unlocked, true);
  assertEquals(json.reconciliation_outcome, 'processed');
  assertEquals(repo.webhooks[0].event_id, 'reconcile:pay_captured_1');
});

Deno.test('verify-payment service_role batch reconciliation recovers crashed gateway_order_id=null via receipt', async () => {
  const repo = new InMemoryPaymentRepo();
  seedRepoAndGateway(repo);
  repo.orders[0].gateway_order_id = null;

  const gateway = new MockRazorpayGateway();
  gateway.ordersByReceipt.set(ORDER_ID, [
    { id: 'order_rzp_recovered', amount: 19900, currency: 'INR', receipt: ORDER_ID, status: 'paid' },
  ]);
  gateway.paymentsByOrder.set('order_rzp_recovered', [
    { id: 'pay_rec_1', order_id: 'order_rzp_recovered', amount: 19900, currency: 'INR', status: 'captured' },
  ]);

  const res = await handleVerifyPayment(makeVerifyReq({}, SERVICE_KEY), {
    verifyToken: createStaticTokenVerifier({}),
    repo,
    gateway,
    razorpayKeySecret: KEY_SECRET,
    serviceRoleKey: SERVICE_KEY,
  });

  assertEquals(res.status, 200);
  const json = await res.json();
  assertEquals(json.mode, 'batch_reconciliation');
  assertEquals(json.results[0].unlocked, true);
  assertEquals(repo.orders[0].gateway_order_id, 'order_rzp_recovered');
});
