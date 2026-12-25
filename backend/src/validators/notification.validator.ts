import { z } from 'zod';

const token = z.string().trim().min(20).max(4096);

export const entryParams = z.object({ id: z.uuid() });
export const deviceBody = z.object({ token, platform: z.enum(['android', 'ios']) }).strict();
export const removeDeviceBody = z.object({ token }).strict();
