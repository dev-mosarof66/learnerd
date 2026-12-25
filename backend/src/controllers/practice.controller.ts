import type { Request, Response } from 'express';
import { userId } from '../middlewares/authenticate';
import { listSituations, polishMessage, situationPack } from '../services/practice.service';
import { latestResult } from '../services/recommendation.service';
import { isSituationId } from '../services/situations';
import { notFound, parse } from '../utils/errors';
import { polishBody, situationParams } from '../validators/practice.validator';
import { send } from '../views/envelope';
import { situationPackView, polishView, situationView } from '../views/practice.view';

export async function polish(req: Request, res: Response) {
  const body = parse(polishBody, req.body);
  send(req, res, polishView(await polishMessage(body.text, body.tone, userId(req))));
}

export async function situations(req: Request, res: Response) {
  send(req, res, listSituations().map(situationView));
}

/** Phrases and a dialogue at the learner's level (B1 before any check). */
export async function situation(req: Request, res: Response) {
  const { id } = parse(situationParams, req.params);
  // Checked before any query, so a bad id never touches the database.
  if (!isSituationId(id)) throw notFound('Situation');
  const result = await latestResult(userId(req));
  send(req, res, situationPackView(await situationPack(id, result?.levelLabel ?? null)));
}
