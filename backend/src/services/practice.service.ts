import { logger } from '../config/logger';
import { redis } from '../config/redis';
import { unavailable } from '../utils/errors';
import { polishWithGemini, situationWithGemini, type Polished, type Tone } from './practice-ai';
import { recordMistakes } from './resource.service';
import { FALLBACK_PACKS, levelBand, SITUATION_IDS, SITUATIONS, type Situation, type SituationId, type SituationPack } from './situations';

export function listSituations(): Situation[] {
  return SITUATION_IDS.map((id) => SITUATIONS[id]);
}

/**
 * Sora rewrites the message; any Gemini failure is a clean 503. With a user id,
 * the changes are kept for Review mistakes.
 */
export async function polishMessage(message: string, tone: Tone, userId?: string): Promise<Polished> {
  let polished: Polished;
  try {
    polished = await polishWithGemini(message, tone);
  } catch (err) {
    logger.warn({ err: err instanceof Error ? err.message : String(err) }, 'Polish failed');
    throw unavailable('ai_unavailable', "Sora can't polish messages right now. Try again in a minute.");
  }
  if (userId) await recordMistakes(userId, 'polish', polished.changes);
  return polished;
}

const PACK_TTL_SECONDS = 7 * 24 * 3600;
/** A fallback is cached briefly, so an outage doesn't send every request to Gemini. */
const FALLBACK_TTL_SECONDS = 10 * 60;
const packKey = (id: SituationId, band: string) => `practice:situation:v1:${id}:${band}`;

/** Packs being written, so concurrent misses share one Gemini call. */
const inFlight = new Map<string, Promise<SituationPack>>();

async function cached(key: string): Promise<SituationPack | null> {
  try {
    const raw = await redis.get(key);
    return raw ? (JSON.parse(raw) as SituationPack) : null;
  } catch (err) {
    logger.warn({ err: err instanceof Error ? err.message : String(err) }, 'Situation cache read failed');
    return null;
  }
}

async function store(key: string, pack: SituationPack, ttl: number): Promise<void> {
  try {
    await redis.set(key, JSON.stringify(pack), 'EX', ttl);
  } catch (err) {
    logger.warn({ err: err instanceof Error ? err.message : String(err) }, 'Situation cache write failed');
  }
}

/** A situation pack at the learner's level band: Redis, else Gemini, else the fixed pack. */
export async function situationPack(id: SituationId, levelLabel: string | null): Promise<Situation & SituationPack> {
  const band = levelBand(levelLabel);
  const key = packKey(id, band);
  const hit = await cached(key);
  if (hit) return { ...SITUATIONS[id], ...hit };

  let job = inFlight.get(key);
  if (!job) {
    job = (async () => {
      try {
        const pack = await situationWithGemini(id, band);
        await store(key, pack, PACK_TTL_SECONDS);
        return pack;
      } catch (err) {
        logger.warn({ err: err instanceof Error ? err.message : String(err), situation: id }, 'Situation pack fell back');
        const pack = FALLBACK_PACKS[id];
        await store(key, pack, FALLBACK_TTL_SECONDS);
        return pack;
      }
    })().finally(() => inFlight.delete(key));
    inFlight.set(key, job);
  }
  return { ...SITUATIONS[id], ...(await job) };
}
