// Home Tutorly — Deno Tests: create-payment-order Auth, Authoritative Pricing, Idempotency & Concurrency

import { assertEquals } from '@std/assert';
import { handleCreatePaymentOrder } from '../create-payment-order/handler.ts';
import { GatewayHttpError } from '../_shared/razorpay.ts';
import {
  createStaticTokenVerifier,
  InMemoryPaymentRepo,
  MockRazorpayGateway,
} from './_mock_backend.ts';

const TEACHER_ID = '33333333-3333-3333-3333-333333333333';
const OTHER_TEACHER_ID = '44444444-4444-4444-4444-444444444444';
const PARENT_ID = '11111111-1111-1111-1111-111111111111';
const MATCH_ID = 'bbbb1111-1111-1111-1111-111111111111';

function seedValidMatch(repo: InMemoryPaymentRepo) {
  repo.profiles.set(TEACHER_ID, { id: TEACHER_ID, status: 'active' });
  repo.roles.add(`${TEACHER_ID}:teacher`);
  repo.teacherProfiles.set(TEACHER_ID, { user_id: TEACHER_ID, verification_status: 'approved' });
  repo.matches.set(MATCH_ID, {
    id: MATCH_ID,
    parent_id: PARENT_ID,
    teacher_id: TEACHER_ID,
    status: 'parent_interested',
  });
}

function makeOrderRequest(body: Record<string, unknown>, token = 'tok_teacher'): Request {
  return new Request('https://edge.local/create-payment-order', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: JSON.stringify(body),
  });
}

Deno.test('create-payment-order rejects client amount manipulation with 400 and zero gateway calls', async () => {
  const repo = new InMemoryPaymentRepo();
  seedValidMatch(repo);
  const gateway = new MockRazorpayGateway();

  const res = await handleCreatePaymentOrder(
    makeOrderRequest({
      match_id: MATCH_ID,
      purpose: 'contact_unlock',
      client_idempotency_key: '11111111-1111-4111-8111-111111111111',
      amount_minor: 100,
    }),
    {
      verifyToken: createStaticTokenVerifier({ tok_teacher: TEACHER_ID }),
      repo,
      gateway,
      razorpayKeyId: 'rzp_test_key_public',
    },
  );

  assertEquals(res.status, 400);
  const json = await res.json();
  assertEquals(json.error.code, 'CLIENT_FIELD_FORBIDDEN');
  assertEquals(gateway.createOrderCalls, 0);
  assertEquals(repo.orders.length, 0);
});

Deno.test('create-payment-order rejects unapproved or suspended teachers and non-owners (403)', async () => {
  const repo = new InMemoryPaymentRepo();
  seedValidMatch(repo);
  repo.profiles.set(OTHER_TEACHER_ID, { id: OTHER_TEACHER_ID, status: 'active' });
  repo.roles.add(`${OTHER_TEACHER_ID}:teacher`);
  repo.teacherProfiles.set(OTHER_TEACHER_ID, {
    user_id: OTHER_TEACHER_ID,
    verification_status: 'approved',
  });
  const gateway = new MockRazorpayGateway();

  const wrongOwnerRes = await handleCreatePaymentOrder(
    makeOrderRequest(
      { match_id: MATCH_ID, client_idempotency_key: 'key-other' },
      'tok_other',
    ),
    {
      verifyToken: createStaticTokenVerifier({ tok_other: OTHER_TEACHER_ID }),
      repo,
      gateway,
      razorpayKeyId: 'rzp_test_key_public',
    },
  );
  assertEquals(wrongOwnerRes.status, 403);

  repo.teacherProfiles.set(TEACHER_ID, { user_id: TEACHER_ID, verification_status: 'pending' });
  const unapprovedRes = await handleCreatePaymentOrder(
    makeOrderRequest({ match_id: MATCH_ID, client_idempotency_key: 'key-pending' }),
    {
      verifyToken: createStaticTokenVerifier({ tok_teacher: TEACHER_ID }),
      repo,
      gateway,
      razorpayKeyId: 'rzp_test_key_public',
    },
  );
  assertEquals(unapprovedRes.status, 403);
  assertEquals(gateway.createOrderCalls, 0);
});

Deno.test('create-payment-order enforces idempotent retry and handles expired order rotation cleanly', async () => {
  const repo = new InMemoryPaymentRepo();
  seedValidMatch(repo);
  const gateway = new MockRazorpayGateway();
  const deps = {
    verifyToken: createStaticTokenVerifier({ tok_teacher: TEACHER_ID }),
    repo,
    gateway,
    razorpayKeyId: 'rzp_test_key_public',
    now: () => new Date('2026-12-19T10:00:00.000Z'),
  };

  const first = await handleCreatePaymentOrder(
    makeOrderRequest({ match_id: MATCH_ID, client_idempotency_key: 'idem-1' }),
    deps,
  );
  assertEquals(first.status, 201);
  const firstJson = await first.json();
  assertEquals(firstJson.order.amount_minor, 19900);
  assertEquals(firstJson.reused, false);
  assertEquals(gateway.createOrderCalls, 1);

  // Repeat with same key -> returns same order with 0 additional Razorpay order calls
  const retry = await handleCreatePaymentOrder(
    makeOrderRequest({ match_id: MATCH_ID, client_idempotency_key: 'idem-1' }),
    deps,
  );
  assertEquals(retry.status, 200);
  const retryJson = await retry.json();
  assertEquals(retryJson.reused, true);
  assertEquals(retryJson.order.order_id, firstJson.order.order_id);
  assertEquals(gateway.createOrderCalls, 1);

  // Fast-forward past 30-min expiry -> reusing old key fails with 409 and marks old order failed
  const expiredRes = await handleCreatePaymentOrder(
    makeOrderRequest({ match_id: MATCH_ID, client_idempotency_key: 'idem-1' }),
    { ...deps, now: () => new Date('2026-12-19T10:35:00.000Z') },
  );
  assertEquals(expiredRes.status, 409);

  // New fresh idempotency key succeeds after expired order transitioned to failed
  const rotated = await handleCreatePaymentOrder(
    makeOrderRequest({ match_id: MATCH_ID, client_idempotency_key: 'idem-2' }),
    { ...deps, now: () => new Date('2026-12-19T10:36:00.000Z') },
  );
  assertEquals(rotated.status, 201);
  assertEquals(gateway.createOrderCalls, 2);
});

Deno.test('INT-05: Concurrent multi-session order creation yields 1 gateway order and reuses winner on 23505 race', async () => {
  const repo = new InMemoryPaymentRepo();
  seedValidMatch(repo);
  repo.simulateOrderInsertYieldMs = 15;
  const gateway = new MockRazorpayGateway();
  const deps = {
    verifyToken: createStaticTokenVerifier({ tok_teacher: TEACHER_ID }),
    repo,
    gateway,
    razorpayKeyId: 'rzp_test_key_public',
  };

  const [r1, r2] = await Promise.all([
    handleCreatePaymentOrder(
      makeOrderRequest({ match_id: MATCH_ID, client_idempotency_key: 'sess-A' }),
      deps,
    ),
    handleCreatePaymentOrder(
      makeOrderRequest({ match_id: MATCH_ID, client_idempotency_key: 'sess-B' }),
      deps,
    ),
  ]);

  const j1 = await r1.json();
  const j2 = await r2.json();
  assertEquals(r1.status === 201 || r2.status === 201, true);
  assertEquals(r1.status === 200 || r2.status === 200, true);
  assertEquals(j1.order.order_id, j2.order.order_id);
  assertEquals(gateway.createOrderCalls, 1);
  assertEquals(repo.orders.length, 1);
});

Deno.test('create-payment-order marks local row failed if Razorpay POST /orders fails (502)', async () => {
  const repo = new InMemoryPaymentRepo();
  seedValidMatch(repo);
  const gateway = new MockRazorpayGateway();
  gateway.failCreateOrderError = new GatewayHttpError(502, 'BAD_GATEWAY', 'Razorpay down');

  const res = await handleCreatePaymentOrder(
    makeOrderRequest({ match_id: MATCH_ID, client_idempotency_key: 'idem-gw-fail' }),
    {
      verifyToken: createStaticTokenVerifier({ tok_teacher: TEACHER_ID }),
      repo,
      gateway,
      razorpayKeyId: 'rzp_test_key_public',
    },
  );

  assertEquals(res.status, 502);
  assertEquals(repo.orders.length, 1);
  assertEquals(repo.orders[0].status, 'failed');
});
