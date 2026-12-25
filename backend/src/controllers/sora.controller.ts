import type { Request, Response } from 'express';
import { greetingAudio } from '../services/sora-voice.service';
import { parse } from '../utils/errors';
import { greetingInput } from '../validators/sora.validator';

/**
 * Sora saying a line with the learner's name (WAV): "Great work, Rafi!" or
 * "Hello Rafi, good evening! ...". The name comes in the body so it stays out of URLs and logs.
 */
export async function greeting(req: Request, res: Response) {
  const wav = await greetingAudio(parse(greetingInput, req.body));
  res.set({ 'Content-Type': 'audio/wav', 'Cache-Control': 'private, max-age=86400' }).send(wav);
}
