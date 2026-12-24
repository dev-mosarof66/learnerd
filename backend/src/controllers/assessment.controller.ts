import type { Request, Response } from 'express';
import { userId } from '../middlewares/authenticate';
import * as checks from '../services/assessment.service';
import { parse } from '../utils/errors';
import { assessmentToken, claimBody, responseBody, sessionParams, startBody } from '../validators/assessment.validator';
import { nextItemView, resultView, sessionView, startedView } from '../views/assessment.view';
import { send } from '../views/envelope';

const sessionId = (req: Request) => parse(sessionParams, req.params).sessionId;

/** The signed-in learner (if any) and the check's token (if sent). */
function actor(req: Request): checks.Actor {
  const header = req.get('x-assessment-token');
  return { userId: req.auth?.userId, token: header ? parse(assessmentToken, header) : undefined };
}

/** Public: anyone can start a level check; it's scored here, never on the device. */
export async function start(req: Request, res: Response) {
  const body = parse(startBody, req.body);
  const { session, token } = await checks.startAssessment(req.auth?.userId ?? null, body.mode, body.beginner);
  send(req, res, startedView(session, token), 201);
}

export async function show(req: Request, res: Response) {
  send(req, res, sessionView(await checks.getSession(actor(req), sessionId(req))));
}

export async function nextItem(req: Request, res: Response) {
  send(req, res, nextItemView(await checks.nextItem(actor(req), sessionId(req))));
}

export async function answer(req: Request, res: Response) {
  const id = sessionId(req);
  const body = parse(responseBody, req.body);
  send(req, res, await checks.respond(actor(req), id, body.itemId, body.answer), 201);
}

export async function pause(req: Request, res: Response) {
  send(req, res, sessionView(await checks.setPaused(actor(req), sessionId(req), true)));
}

export async function resume(req: Request, res: Response) {
  send(req, res, sessionView(await checks.setPaused(actor(req), sessionId(req), false)));
}

export async function complete(req: Request, res: Response) {
  send(req, res, resultView(await checks.complete(actor(req), sessionId(req))));
}

export async function results(req: Request, res: Response) {
  send(req, res, resultView(await checks.getResult(actor(req), sessionId(req))));
}

/** After login: attach a check taken before login to this account. */
export async function claim(req: Request, res: Response) {
  const id = sessionId(req);
  const body = parse(claimBody, req.body);
  send(req, res, resultView(await checks.claim(userId(req), id, body.token)));
}

export async function history(req: Request, res: Response) {
  send(req, res, (await checks.history(userId(req))).map(resultView));
}
