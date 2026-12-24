import type { Request, Response } from 'express';
import { userId } from '../middlewares/authenticate';
import * as profiles from '../services/profile.service';
import { parse } from '../utils/errors';
import { modeBody, preferencesPatch, profilePatch } from '../validators/profile.validator';
import { send } from '../views/envelope';
import { modeView, preferencesView, profileView } from '../views/profile.view';

export async function show(req: Request, res: Response) {
  send(req, res, profileView(await profiles.getProfile(userId(req))));
}

export async function update(req: Request, res: Response) {
  const body = parse(profilePatch, req.body);
  send(req, res, profileView(await profiles.updateProfile(userId(req), body)));
}

export async function showPreferences(req: Request, res: Response) {
  send(req, res, preferencesView(await profiles.getPreferences(userId(req))));
}

export async function updatePreferences(req: Request, res: Response) {
  const body = parse(preferencesPatch, req.body);
  send(req, res, preferencesView(await profiles.updatePreferences(userId(req), body)));
}

export async function listModes(req: Request, res: Response) {
  send(req, res, (await profiles.listModes(userId(req))).map(modeView));
}

export async function showMode(req: Request, res: Response) {
  const m = await profiles.activeMode(userId(req));
  send(req, res, m ? modeView(m) : null);
}

export async function switchMode(req: Request, res: Response) {
  const body = parse(modeBody, req.body);
  send(req, res, modeView(await profiles.switchMode(userId(req), body.mode)));
}
