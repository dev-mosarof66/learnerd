import { describe, expect, it, vi } from 'vitest';
import { codeMessage, sendSmsNetBd, smsNetBdNumber, SmsRejected } from '../src/services/sms.service';

const reply = (body: unknown, status = 200) => vi.fn(async () => new Response(JSON.stringify(body), { status })) as unknown as typeof fetch;

describe('sms.net.bd', () => {
  it('posts the number without the plus sign', async () => {
    const f = reply({ error: 0, msg: 'Request successfully submitted', data: { request_id: 1 } });
    await sendSmsNetBd('+8801521000000', codeMessage('123456', 5), f);
    const [url, init] = (f as unknown as ReturnType<typeof vi.fn>).mock.calls[0]!;
    expect(url).toBe('https://api.sms.net.bd/sendsms');
    const form = new URLSearchParams((init as RequestInit).body as URLSearchParams);
    expect(form.get('to')).toBe('8801521000000');
    expect(form.get('msg')).toBe('Your LearNerd code is 123456. It expires in 5 minutes.');
    expect(smsNetBdNumber('8801521000000')).toBe('8801521000000');
  });

  it('accepts the success code as a string', async () => {
    await expect(sendSmsNetBd('+8801521000000', 'hi', reply({ error: '0' }))).resolves.toBeUndefined();
  });

  it('does not retry a final error such as low balance', async () => {
    await expect(sendSmsNetBd('+8801521000000', 'hi', reply({ error: 417, msg: 'Insufficient balance' }))).rejects.toBeInstanceOf(
      SmsRejected,
    );
  });

  it('retries a server error', async () => {
    const e = await sendSmsNetBd('+8801521000000', 'hi', reply({ error: 409, msg: 'Unknown' })).catch((x) => x);
    expect(e).toBeInstanceOf(Error);
    expect(e).not.toBeInstanceOf(SmsRejected);
    await expect(sendSmsNetBd('+8801521000000', 'hi', reply({}, 502))).rejects.not.toBeInstanceOf(SmsRejected);
  });
});
