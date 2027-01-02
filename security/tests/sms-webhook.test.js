import { test, expect } from 'bun:test';
import { authorizedSmsWebhook, smsOrderId } from '../../supabase/functions/send-order-sms/webhook-auth.ts';
const secret = 'test-only-webhook-secret-not-a-real-key-32';
test('SMS rejects anonymous requests and unconfigured authentication', async () => {
  const request = new Request('https://example.test', { method: 'POST' });
  expect(await authorizedSmsWebhook(request, secret)).toBe(false);
  expect(await authorizedSmsWebhook(request, undefined)).toBe(false);
});
test('SMS rejects client bearer tokens and wrong webhook secrets', async () => {
  const request = new Request('https://example.test', { headers: { authorization: 'Bearer test-client-token', 'x-shehara-webhook-secret': 'wrong' } });
  expect(await authorizedSmsWebhook(request, secret)).toBe(false);
});
test('configured server webhook is accepted without sending SMS', async () => {
  const request = new Request('https://example.test', { headers: { 'x-shehara-webhook-secret': secret } });
  expect(await authorizedSmsWebhook(request, secret)).toBe(true);
});
test('malformed order identifiers are rejected', () => {
  expect(smsOrderId('arbitrary-user-id')).toBeNull();
  expect(smsOrderId('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa')).not.toBeNull();
});
