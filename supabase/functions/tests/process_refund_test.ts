// Home Tutorly — Deno Tests: process-refund C-01 Fail-Closed Gate, RBAC, Cap & Concurrency

import { assertEquals } from '@std/assert';
import { GatewayHttpError } from '../_shared/razorpay.ts';
import { handleProcessRefund } from '../process-refund/handler.ts';
import {
  createStaticTokenVerifier,
  InMemoryPaymentRepo,
  MockRazorpayGateway,
} from './_mock_backend.ts';

const ADMIN_REFUND_ID = '77777777-7777-7777-7777-777777777777';
const LIMITED_ADMIN_ID = '66666666-6666-6666-6666-666666666666';
const TEACHER_ID = '33333333-3333-3333-3333-333333333333';
const MATCH_ID = 'bbbb1111-1111-1111-1111-111111111111';
const ORDER_ID = 'dddd1111-1111-1111-1111-111111111111';
const TX_ID = 'eeee1111-1111-1111-1111-111111111111';

function seedRefundFixtures(repo: InMemoryPaymentRepo) {
  repo.profiles.set(ADMIN_REFUND_ID, { id: ADMIN_REFUND_ID, status: 'active' });
  repo.roles.add(`${ADMIN_REFUND_ID}:admin`);
  repo.adminPermissions.add(`${ADMIN_REFUND_ID}:payments.refund`);

  repo.profiles.set(LIMITED_ADMIN_ID, { id: LIMITED_ADMIN_ID, status: 'active' });
  repo.roles.add(`${LIMITED_ADMIN_ID}:admin`);

  repo.profiles.set(TEACHER_ID, { id: TEACHER_ID, status: 'active' });
  repo.roles.add(`${TEACHER_ID}:teacher`);

  repo.orders.push({
    id: ORDER_ID,
    user_id: TEACHER_ID,
    match_id: MATCH_ID,
    purpose: 'contact_unlock',
    client_idempotency_key: 'k1',
    amount_minor: 19900,
    currency: 'INR',
    gateway: 'razorpay',
    gateway_order_id: 'order_rzp_1',
    status: 'captured',
    expires_at: '2026-12-19T12:00:00.000Z',
    created_at: '2026-12-19T10:00:00.000Z',
    updated_at: '2026-12-19T10:00:00.000Z',
  });
  repo.transactions.push({
    id: TX_ID,
    order_id: ORDER_ID,
    gateway_payment_id: 'pay_rzp_1',
    amount_minor: 19900,
    status: 'captured',
    reconciliation_flag: null,
    reconciliation_reason: null,
    created_at: '2026-12-19T10:00:00.000Z',
  });
}

function makeRefundReq(body: Record<string, unknown>, token = 'tok_refund_admin'): Request {
  return new Request('https://edge.local/process-refund', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${token}`,
    },
    body: JSON.stringify(body),
  });
}

Deno.test('process-refund fails closed (403) when C-01 refund_policy is pending approval', async () => {
  const repo = new InMemoryPaymentRepo();
  seedRefundFixtures(repo);
  const gateway = new MockRazorpayGateway();

  const res = await handleProcessRefund(
    makeRefundReq({ transaction_id: TX_ID, amount_minor: 19900, reason: 'Duplicate charge' }),
    {
      verifyToken: createStaticTokenVerifier({ tok_refund_admin: ADMIN_REFUND_ID }),
      repo,
      gateway,
    },
  );

  assertEquals(res.status, 403);
  assertEquals((await res.json()).error.code, 'REFUND_POLICY_PENDING_APPROVAL');
  assertEquals(gateway.createRefundCalls, 0);
  assertEquals(repo.refunds.length, 0);
});

Deno.test('process-refund denies non-admins and admins lacking payments.refund (403)', async () => {
  const repo = new InMemoryPaymentRepo();
  seedRefundFixtures(repo);
  repo.refundPolicy = { c01_approved: true };
  const gateway = new MockRazorpayGateway();
  const deps = {
    verifyToken: createStaticTokenVerifier({
      tok_teacher: TEACHER_ID,
      tok_limited: LIMITED_ADMIN_ID,
    }),
    repo,
    gateway,
  };

  assertEquals(
    (await handleProcessRefund(makeRefundReq({ transaction_id: TX_ID, amount_minor: 5000, reason: 'Unauthorized' }, 'tok_teacher'), deps)).status,
    403,
  );
  assertEquals(
    (await handleProcessRefund(makeRefundReq({ transaction_id: TX_ID, amount_minor: 5000, reason: 'Missing perm' }, 'tok_limited'), deps)).status,
    403,
  );
  assertEquals(gateway.createRefundCalls, 0);
});

Deno.test('process-refund blocks duplicate/concurrent and over-capture refunds even once policy enabled', async () => {
  const repo = new InMemoryPaymentRepo();
  seedRefundFixtures(repo);
  repo.refundPolicy = { c01_approved: true, max_refund_window_days: 7 };
  const gateway = new MockRazorpayGateway();
  const deps = {
    verifyToken: createStaticTokenVerifier({ tok_refund_admin: ADMIN_REFUND_ID }),
    repo,
    gateway,
    now: () => new Date('2026-12-19T12:00:00.000Z'),
  };

  // Partial refund 12000 succeeds; parallel second 12000 is blocked by cap/active guard
  const [res1, res2] = await Promise.all([
    handleProcessRefund(
      makeRefundReq({ transaction_id: TX_ID, amount_minor: 12000, reason: 'Partial refund A' }),
      deps,
    ),
    handleProcessRefund(
      makeRefundReq({ transaction_id: TX_ID, amount_minor: 12000, reason: 'Partial refund B' }),
      deps,
    ),
  ]);

  const statuses = [res1.status, res2.status].sort();
  assertEquals(statuses, [201, 409]);
  assertEquals(gateway.createRefundCalls, 1);
  assertEquals(repo.refunds.length, 1);
  assertEquals(repo.orders[0].status, 'partially_refunded');
  assertEquals(repo.transactions[0].status, 'captured');

  // Remaining captured balance = 7900; attempting 8000 must fail 422
  const overRes = await handleProcessRefund(
    makeRefundReq({ transaction_id: TX_ID, amount_minor: 8000, reason: 'Over remaining balance' }),
    deps,
  );
  assertEquals(overRes.status, 422);
  assertEquals(gateway.createRefundCalls, 1);
});

Deno.test('process-refund preserves captured tx and marks refund failed when gateway refund fails (502)', async () => {
  const repo = new InMemoryPaymentRepo();
  seedRefundFixtures(repo);
  repo.refundPolicy = { c01_approved: true };
  const gateway = new MockRazorpayGateway();
  gateway.failCreateRefundError = new GatewayHttpError(502, 'GATEWAY_ERR', 'Razorpay refund down');

  const res = await handleProcessRefund(
    makeRefundReq({ transaction_id: TX_ID, amount_minor: 19900, reason: 'Valid refund attempt' }),
    {
      verifyToken: createStaticTokenVerifier({ tok_refund_admin: ADMIN_REFUND_ID }),
      repo,
      gateway,
    },
  );

  assertEquals(res.status, 502);
  assertEquals(repo.refunds.length, 1);
  assertEquals(repo.refunds[0].status, 'failed');
  assertEquals(repo.transactions[0].status, 'captured');
  assertEquals(repo.auditLogs[0].action, 'refund_gateway_failed');
});
