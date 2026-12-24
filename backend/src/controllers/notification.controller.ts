import type { Request, Response } from 'express';
import { userId } from '../middlewares/authenticate';
import { getPreferences, updatePreferences } from '../services/profile.service';
import { parse } from '../utils/errors';
import { notificationPrefsPatch } from '../validators/profile.validator';
import { send } from '../views/envelope';
import { notificationPrefsView } from '../views/profile.view';

export async function show(req: Request, res: Response) {
  send(req, res, notificationPrefsView(await getPreferences(userId(req))));
}

/** Reminder on/off and time; reschedules the daily job. */
export async function update(req: Request, res: Response) {
  const body = parse(notificationPrefsPatch, req.body);
  send(req, res, notificationPrefsView(await updatePreferences(userId(req), body)));
}
