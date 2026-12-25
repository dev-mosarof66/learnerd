import { resolve } from 'node:path';

/** backend/public/audio, from src/ (tsx) and dist/ alike. */
export const AUDIO_DIR = resolve(__dirname, '../../public/audio');

/** Generated speech that is cached on disk (not committed). */
export const TTS_CACHE_DIR = resolve(__dirname, '../../var/tts-cache');
