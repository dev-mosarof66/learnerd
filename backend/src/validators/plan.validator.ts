import { z } from 'zod';

export const planParams = z.object({ planId: z.uuid() });
