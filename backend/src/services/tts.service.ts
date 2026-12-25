import { gemini } from '../config/gemini';
import { env } from '../config/env';

export interface SpeechRequest {
  text: string;
  /** A Gemini prebuilt voice, e.g. "Kore" or "Charon". */
  voice: string;
  /** BCP-47 accent hint, e.g. "en-GB", "en-US", "en-AU", "en-IN". */
  languageCode?: string;
  /** Audio tags that steer delivery and are not spoken, e.g. ["upbeat", "slowly"]. */
  tags?: string[];
  /** Sampling. Temperature 0 with a fixed seed gives the same delivery on every request. */
  temperature?: number;
  seed?: number;
}

export interface Speech {
  /** 16-bit little-endian mono PCM. */
  pcm: Buffer;
  sampleRate: number;
}

/** Speaks `text` with Gemini text-to-speech. */
export async function synthesize({ text, voice, languageCode, tags = [], temperature, seed }: SpeechRequest): Promise<Speech> {
  // Bracketed tags steer delivery without being spoken; longer directions get read aloud.
  const prompt = [...tags.map((t) => `[${t}]`), text].join(' ');
  // The streaming call finishes about twice as fast as the one-shot call (≈1.5 s vs ≈3 s
  // for a short line), so collect its chunks even though we need the whole clip.
  const stream = await retryOnNetworkError(() =>
    gemini().models.generateContentStream({
      model: env.GEMINI_TTS_MODEL,
      contents: [{ role: 'user', parts: [{ text: prompt }] }],
      config: {
        ...(temperature !== undefined ? { temperature } : {}),
        ...(seed !== undefined ? { seed } : {}),
        responseModalities: ['AUDIO'],
        speechConfig: {
          ...(languageCode ? { languageCode } : {}),
          voiceConfig: { prebuiltVoiceConfig: { voiceName: voice } },
        },
      },
    }),
  );
  const chunks: Buffer[] = [];
  let mimeType = '';
  let finish: string | undefined;
  for await (const res of stream) {
    const candidate = res.candidates?.[0];
    finish = candidate?.finishReason ?? finish;
    for (const p of candidate?.content?.parts ?? []) {
      if (!p.inlineData?.data) continue;
      mimeType ||= p.inlineData.mimeType ?? '';
      chunks.push(Buffer.from(p.inlineData.data, 'base64'));
    }
  }
  if (!chunks.length) throw new Error(`Gemini returned no audio (finish: ${finish ?? 'unknown'})`);
  const rate = /rate=(\d+)/.exec(mimeType)?.[1];
  return cleanSpeech({ pcm: Buffer.concat(chunks), sampleRate: rate ? Number(rate) : 24_000 });
}

/**
 * Gemini TTS ends each clip with a ~2 kHz full-scale beep (about 180 ms, after
 * the speech has faded). This cuts it off, fades both ends to avoid clicks and
 * pads the end with a little silence.
 */
export function cleanSpeech({ pcm, sampleRate }: Speech): Speech {
  const samples = new Int16Array(pcm.buffer, pcm.byteOffset, pcm.length >> 1);
  const win = Math.round(sampleRate * 0.01); // 10 ms windows
  const peak = (from: number) => {
    let m = 0;
    for (let i = from; i < Math.min(from + win, samples.length); i++) m = Math.max(m, Math.abs(samples[i]));
    return m;
  };
  // Walk back over the burst: near full scale, or the digital silence inside it.
  let end = samples.length;
  let burst = 0;
  while (end - win > 0) {
    const p = peak(end - win);
    if (p < 0.8 * 32767 && p > 8) break;
    end -= win;
    burst += win;
  }
  // Only treat it as the beep if it is long enough and the speech had faded before it.
  if (burst < sampleRate * 0.05 || burst > sampleRate * 0.5 || peak(end - win) > 0.1 * 32767) end = samples.length;

  const fadeIn = Math.min(Math.round(sampleRate * 0.01), end);
  const fadeOut = Math.min(Math.round(sampleRate * 0.04), end);
  const pad = Math.round(sampleRate * 0.3);
  const out = new Int16Array(end + pad);
  out.set(samples.subarray(0, end));
  for (let i = 0; i < fadeIn; i++) out[i] = Math.round((out[i] * i) / fadeIn);
  for (let i = 0; i < fadeOut; i++) out[end - 1 - i] = Math.round((out[end - 1 - i] * i) / fadeOut);
  return { pcm: Buffer.from(out.buffer), sampleRate };
}

/** Wraps raw PCM in a WAV header. */
export function toWav({ pcm, sampleRate }: Speech): Buffer {
  const header = Buffer.alloc(44);
  header.write('RIFF', 0);
  header.writeUInt32LE(36 + pcm.length, 4);
  header.write('WAVE', 8);
  header.write('fmt ', 12);
  header.writeUInt32LE(16, 16);
  header.writeUInt16LE(1, 20); // PCM
  header.writeUInt16LE(1, 22); // mono
  header.writeUInt32LE(sampleRate, 24);
  header.writeUInt32LE(sampleRate * 2, 28);
  header.writeUInt16LE(2, 32);
  header.writeUInt16LE(16, 34);
  header.write('data', 36);
  header.writeUInt32LE(pcm.length, 40);
  return Buffer.concat([header, pcm]);
}

/** Runs [call] again once when the connection itself failed (a timeout or reset on the way to Gemini). */
async function retryOnNetworkError<T>(call: () => Promise<T>): Promise<T> {
  try {
    return await call();
  } catch (err) {
    const msg = err instanceof Error ? `${err.message} ${String((err as { cause?: { code?: string } }).cause?.code ?? '')}` : '';
    if (!/fetch failed|ECONNRESET|ETIMEDOUT|UND_ERR_CONNECT_TIMEOUT|EAI_AGAIN/.test(msg)) throw err;
    return call();
  }
}

/**
 * Evens out loudness so every line plays at the same level: trims leading silence,
 * scales the speech to a fixed loudness (RMS of the voiced part) and keeps peaks
 * under -1.5 dBFS. Used for Sora's bundled lines and the greetings made live.
 */
export function levelSpeech({ pcm, sampleRate }: Speech, targetDb = -18): Speech {
  const s = new Int16Array(pcm.buffer, pcm.byteOffset, Math.floor(pcm.length / 2));
  const win = Math.max(1, Math.round(sampleRate * 0.02));
  const quiet = 32768 * 10 ** (-50 / 20);
  let start = 0;
  for (; start + win < s.length; start += win) {
    let peak = 0;
    for (let k = start; k < start + win; k++) peak = Math.max(peak, Math.abs(s[k]));
    if (peak > quiet) break;
  }
  start = Math.max(0, start - Math.round(sampleRate * 0.03));
  let sum = 0;
  let n = 0;
  let peak = 1;
  for (let i = start; i + win <= s.length; i += win) {
    let e = 0;
    for (let k = i; k < i + win; k++) {
      e += s[k] * s[k];
      peak = Math.max(peak, Math.abs(s[k]));
    }
    if (Math.sqrt(e / win) > 32768 * 10 ** (-40 / 20)) {
      sum += e;
      n += win;
    }
  }
  const rms = n ? Math.sqrt(sum / n) : 1;
  const gain = Math.min((32768 * 10 ** (targetDb / 20)) / rms, (32767 * 10 ** (-1.5 / 20)) / peak);
  const out = Buffer.alloc((s.length - start) * 2);
  for (let i = start; i < s.length; i++) out.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(s[i] * gain))), (i - start) * 2);
  return { pcm: out, sampleRate };
}
