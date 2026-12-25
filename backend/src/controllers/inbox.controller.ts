import type { Request, Response } from 'express';
import { userId } from '../middlewares/authenticate';
import * as notifications from '../services/notification.service';
import { pushEnabled } from '../services/push.service';
import { parse } from '../utils/errors';
import { deviceBody, entryParams, removeDeviceBody } from '../validators/notification.validator';
import { noContent, send } from '../views/envelope';
import { inboxView } from '../views/notification.view';

export async function list(req: Request, res: Response) {
  send(req, res, inboxView(await notifications.inbox(userId(req))));
}

export async function read(req: Request, res: Response) {
  await notifications.markRead(userId(req), parse(entryParams, req.params).id);
  noContent(res);
}

export async function remove(req: Request, res: Response) {
  await notifications.remove(userId(req), parse(entryParams, req.params).id);
  noContent(res);
}

export async function sendTest(req: Request, res: Response) {
  send(req, res, { pushed: await notifications.sendTest(userId(req)) });
}

/** `pushEnabled` tells the app whether the server sends reminders, so it can drop its own. */
export async function registerDevice(req: Request, res: Response) {
  const body = parse(deviceBody, req.body);
  await notifications.registerDevice(userId(req), body.token, body.platform);
  send(req, res, { pushEnabled: pushEnabled() });
}

export async function removeDevice(req: Request, res: Response) {
  await notifications.removeDevice(userId(req), parse(removeDeviceBody, req.body).token);
  noContent(res);
}
