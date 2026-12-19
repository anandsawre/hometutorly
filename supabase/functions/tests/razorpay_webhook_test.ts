// Home Tutorly — Deno Tests: razorpay-webhook HMAC, Replay, Concurrent Delivery & Manual Review Branches

import { assertEquals } from '@std/assert';
import { computeHmacSha256Hex } from '../_shared/razorpay.ts';
import { handleRazorpayWebhook } from '../razorpay-webhook/handler.ts';
import { InMemoryPaymentRepo } from './_mock_backend.ts';

const WEBHOOK_SECRET = 'whsec_test_unit_only';
const TEACHER_ID = '33333333-3333-3333-3333-333333333333';
const PARENT_ID = '11111111-1111-1111-1111-111111111111';
const MATCH_ID = 'bbbb1111-1111-1111-1111-111111111111';

function seedActiveOrder(
  repo: InMemoryPaymentRepo,
  orderId = 'ord_local_1',
  gwOrderId = 'order_rzp_1',
  status: 'created' | 'failed' | 'captured' = 'created',
) {
  repo.matches.set(MATCH_ID, {
    id: MATCH_ID,
    parent_id: PARENT_ID,
    teacher_id: TEACHER_ID,
    status: status === 'captured' ? 'contact_unlocked' : 'parent_interested',
  });
  repo.orders.push({
    id: orderId,
    user_id: TEACHER_ID,
    match_id: MATCH_ID,
    purpose: 'contact_unlock',
    client_idempotency_key: `key_${orderId}`,
    amount_minor: 19900,
    currency: 'INR',
    gateway: 'razorpay',
    gateway_order_id: gwOrderId,
    status,
    expires_at: '2026-12-19T12:00:00.000Z',
    created_at: '2026-12-19T11:00:00.000Z',
    updated_at: '2026-12-19T11:00:00.000Z',
  });
}

async function signedWebhookRequest(
  payload: Record<string, unknown>,
  eventId: string,
  secret = WEBHOOK_SECRET,
  overrideSig?: string,
): Promise<Request> {
  const rawString = JSON.stringify(payload);
  const rawBytes = new TextEncoder().encode(rawString);
  const sig = overrideSig ?? (await computeHmacSha256Hex(secret, rawBytes));
  return new Request('https://edge.local/razorpay-webhook', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'X-Razorpay-Signature': sig,
      'X-Razorpay-Event-Id': eventId,
    },
    body: rawString,
  });
}

Deno.test('INT-03: Rejects missing, invalid, or body-mutated webhook signature with 401 before DB write', async () => {
  const repo = new InMemoryPaymentRepo();
  seedActiveOrder(repo);

  const missingSigReq = new Request('https://edge.local/razorpay-webhook', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'X-Razorpay-Event-Id': 'evt_1' },
    body: '{"event":"payment.captured"}',
  });
  const missingRes = await handleRazorpayWebhook(missingSigReq, { repo, webhookSecret: WEBHOOK_SECRET });
  assertEquals(missingRes.status, 401);

  const badSigReq = await signedWebhookRequest(
    { event: 'payment.captured' },
    'evt_bad',
    WEBHOOK_SECRET,
    'a'.repeat(64),
  );
  const badRes = await handleRazorpayWebhook(badSigReq, { repo, webhookSecret: WEBHOOK_SECRET });
  assertEquals(badRes.status, 401);

  // Valid signature computed for original JSON, then request body mutated in transit -> 401
  const origStr = JSON.stringify({ event: 'payment.captured', amount: 19900 });
  const origSig = await computeHmacSha256Hex(WEBHOOK_SECRET, new TextEncoder().encode(origStr));
  const mutatedReq = new Request('https://edge.local/razorpay-webhook', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'X-Razorpay-Signature': origSig,
      'X-Razorpay-Event-Id': 'evt_mutated',
    },
    body: JSON.stringify({ event: 'payment.captured', amount: 100 }),
  });
  assertEquals(
    (await handleRazorpayWebhook(mutatedReq, { repo, webhookSecret: WEBHOOK_SECRET })).status,
    401,
  );

  // Zero DB mutations allowed on signature failure
  assertEquals(repo.webhooks.length, 0);
  assertEquals(repo.transactions.length, 0);
  assertEquals(repo.teacherUnlocks.size, 0);
});

Deno.test('Webhook for unknown gateway_order_id persists failed log and rejects with 422', async () => {
  const repo = new InMemoryPaymentRepo();
  const req = await signedWebhookRequest(
    {
      event: 'payment.captured',
      payload: { payment: { entity: { id: 'pay_unk', order_id: 'order_unknown', amount: 19900, currency: 'INR' } } },
    },
    'evt_unknown_order',
  );
  const res = await handleRazorpayWebhook(req, { repo, webhookSecret: WEBHOOK_SECRET });
  assertEquals(res.status, 422);
  assertEquals(repo.webhooks.find((w) => w.event_id === 'evt_unknown_order')?.status, 'failed');
  assertEquals(repo.transactions.length, 0);
});

Deno.test('INT-04/INT-07: Duplicate & concurrent capture events produce 1 tx and 1 unlock cleanly', async () => {
  const repo = new InMemoryPaymentRepo();
  seedActiveOrder(repo);

  const payload = {
    event: 'payment.captured',
    payload: {
      payment: {
        entity: { id: 'pay_rzp_1', order_id: 'order_rzp_1', amount: 19900, currency: 'INR', status: 'captured' },
      },
    },
  };

  const [req1, req2] = await Promise.all([
    signedWebhookRequest(payload, 'evt_same_1'),
    signedWebhookRequest(payload, 'evt_same_1'),
  ]);
  const [res1, res2] = await Promise.all([
    handleRazorpayWebhook(req1, { repo, webhookSecret: WEBHOOK_SECRET }),
    handleRazorpayWebhook(req2, { repo, webhookSecret: WEBHOOK_SECRET }),
  ]);

  assertEquals(res1.status, 200);
  assertEquals(res2.status, 200);
  const outcomes = [(await res1.json()).outcome, (await res2.json()).outcome].sort();
  assertEquals(outcomes, ['duplicate_ignored', 'processed']);
  assertEquals(repo.transactions.length, 1);
  assertEquals(repo.teacherUnlocks.size, 1);

  // Distinct event_id order.paid with SAME pay_rzp_1 -> already_captured
  const outOfOrderReq = await signedWebhookRequest(
    { ...payload, event: 'order.paid' },
    'evt_order_paid_1',
  );
  const outOfOrderRes = await handleRazorpayWebhook(outOfOrderReq, {
    repo,
    webhookSecret: WEBHOOK_SECRET,
  });
  assertEquals(outOfOrderRes.status, 200);
  assertEquals((await outOfOrderRes.json()).outcome, 'already_captured');
  assertEquals(repo.transactions.length, 1);
  assertEquals(repo.teacherUnlocks.size, 1);
});

Deno.test('Second distinct payment ID on captured order returns second_charge_manual_review (V1.6.3 A1)', async () => {
  const repo = new InMemoryPaymentRepo();
  seedActiveOrder(repo);

  const first = await signedWebhookRequest(
    {
      event: 'payment.captured',
      payload: { payment: { entity: { id: 'pay_1', order_id: 'order_rzp_1', amount: 19900, currency: 'INR' } } },
    },
    'evt_first',
  );
  await handleRazorpayWebhook(first, { repo, webhookSecret: WEBHOOK_SECRET });

  const second = await signedWebhookRequest(
    {
      event: 'payment.captured',
      payload: { payment: { entity: { id: 'pay_2_distinct', order_id: 'order_rzp_1', amount: 19900, currency: 'INR' } } },
    },
    'evt_second',
  );
  const res2 = await handleRazorpayWebhook(second, { repo, webhookSecret: WEBHOOK_SECRET });
  assertEquals(res2.status, 200);
  assertEquals((await res2.json()).outcome, 'second_charge_manual_review');
  assertEquals(repo.transactions.length, 2);
  assertEquals(repo.transactions[1].reconciliation_flag, 'second_charge');
  assertEquals(repo.teacherUnlocks.size, 1);
});

Deno.test('Late capture on failed order stays failed and returns late_capture_manual_review with 0 unlocks', async () => {
  const repo = new InMemoryPaymentRepo();
  seedActiveOrder(repo, 'ord_failed_1', 'order_rzp_failed', 'failed');

  const req = await signedWebhookRequest(
    {
      event: 'payment.captured',
      payload: { payment: { entity: { id: 'pay_late_1', order_id: 'order_rzp_failed', amount: 19900, currency: 'INR' } } },
    },
    'evt_late_1',
  );
  const res = await handleRazorpayWebhook(req, { repo, webhookSecret: WEBHOOK_SECRET });
  assertEquals(res.status, 200);
  assertEquals((await res.json()).outcome, 'late_capture_manual_review');
  assertEquals(repo.orders[0].status, 'failed');
  assertEquals(repo.teacherUnlocks.size, 0);
  assertEquals(repo.transactions[0].reconciliation_flag, 'late_capture');
});

Deno.test('Cross-order payment reuse returns 422 and transient DB failure returns 500 while persisting failed webhook evidence', async () => {
  const repo = new InMemoryPaymentRepo();
  seedActiveOrder(repo, 'ord_1', 'order_rzp_1', 'created');
  seedActiveOrder(repo, 'ord_2', 'order_rzp_2', 'created');

  await handleRazorpayWebhook(
    await signedWebhookRequest(
      { event: 'payment.captured', payload: { payment: { entity: { id: 'pay_1', order_id: 'order_rzp_1', amount: 19900, currency: 'INR' } } } },
      'evt_ok_1',
    ),
    { repo, webhookSecret: WEBHOOK_SECRET },
  );

  // Reuse pay_1 on order_rzp_2 -> 23514 rollback + outer failed payment_webhooks evidence persisted + 422
  const reuseRes = await handleRazorpayWebhook(
    await signedWebhookRequest(
      { event: 'payment.captured', payload: { payment: { entity: { id: 'pay_1', order_id: 'order_rzp_2', amount: 19900, currency: 'INR' } } } },
      'evt_reuse_2',
    ),
    { repo, webhookSecret: WEBHOOK_SECRET },
  );
  assertEquals(reuseRes.status, 422);
  const failedRow = repo.webhooks.find((w) => w.event_id === 'evt_reuse_2');
  assertEquals(failedRow?.status, 'failed');
  assertEquals(failedRow?.attempts, 1);

  // Transient DB failure -> 500 + attempts incremented on retry -> replay recovers when DB heals
  repo.forceTransientRpcError = true;
  const errReq1 = await signedWebhookRequest(
    { event: 'payment.captured', payload: { payment: { entity: { id: 'pay_2', order_id: 'order_rzp_2', amount: 19900, currency: 'INR' } } } },
    'evt_transient',
  );
  assertEquals((await handleRazorpayWebhook(errReq1, { repo, webhookSecret: WEBHOOK_SECRET })).status, 500);
  const errReq2 = await signedWebhookRequest(
    { event: 'payment.captured', payload: { payment: { entity: { id: 'pay_2', order_id: 'order_rzp_2', amount: 19900, currency: 'INR' } } } },
    'evt_transient',
  );
  assertEquals((await handleRazorpayWebhook(errReq2, { repo, webhookSecret: WEBHOOK_SECRET })).status, 500);
  assertEquals(repo.webhooks.find((w) => w.event_id === 'evt_transient')?.attempts, 2);

  repo.forceTransientRpcError = false;
  const recoverRes = await handleRazorpayWebhook(
    await signedWebhookRequest(
      { event: 'payment.captured', payload: { payment: { entity: { id: 'pay_2', order_id: 'order_rzp_2', amount: 19900, currency: 'INR' } } } },
      'evt_transient',
    ),
    { repo, webhookSecret: WEBHOOK_SECRET },
  );
  assertEquals(recoverRes.status, 200);
  assertEquals((await recoverRes.json()).outcome, 'duplicate_match_charge_manual_review');
});

Deno.test('payment.failed and refund.processed webhooks persist outcomes safely without corrupting active orders', async () => {
  const repo = new InMemoryPaymentRepo();
  seedActiveOrder(repo, 'ord_1', 'order_rzp_1', 'created');

  const failRes = await handleRazorpayWebhook(
    await signedWebhookRequest(
      { event: 'payment.failed', payload: { payment: { entity: { id: 'pay_fail_1', order_id: 'order_rzp_1', amount: 19900, currency: 'INR' } } } },
      'evt_pay_failed',
    ),
    { repo, webhookSecret: WEBHOOK_SECRET },
  );
  assertEquals(failRes.status, 200);
  assertEquals(repo.orders[0].status, 'created');
  assertEquals(repo.transactions[0].status, 'failed');

  // Capture with a succeeding attempt on same order
  await handleRazorpayWebhook(
    await signedWebhookRequest(
      { event: 'payment.captured', payload: { payment: { entity: { id: 'pay_good_1', order_id: 'order_rzp_1', amount: 19900, currency: 'INR' } } } },
      'evt_pay_good',
    ),
    { repo, webhookSecret: WEBHOOK_SECRET },
  );
  const capturedTx = repo.transactions.find((t) => t.gateway_payment_id === 'pay_good_1')!;

  const refundRow = await repo.insertRefund({
    transactionId: capturedTx.id,
    requestedBy: '88888888-8888-8888-8888-888888888888',
    approvedBy: '88888888-8888-8888-8888-888888888888',
    amountMinor: 19900,
    reason: 'Approved C-01 test refund',
  });
  await repo.updateRefundState(refundRow.id, { status: 'processing', gatewayRefundId: 'rfnd_gw_1' });

  const refundWhRes = await handleRazorpayWebhook(
    await signedWebhookRequest(
      { event: 'refund.processed', payload: { refund: { entity: { id: 'rfnd_gw_1', payment_id: 'pay_good_1', amount: 19900, currency: 'INR' } } } },
      'evt_rfnd_ok',
    ),
    { repo, webhookSecret: WEBHOOK_SECRET },
  );
  assertEquals(refundWhRes.status, 200);
  assertEquals(repo.refunds[0].status, 'succeeded');
  assertEquals(repo.orders[0].status, 'refunded');
  assertEquals(capturedTx.status, 'refunded');
});
