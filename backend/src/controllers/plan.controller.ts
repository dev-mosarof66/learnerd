import type { Request, Response } from 'express';
import { userId } from '../middlewares/authenticate';
import * as plans from '../services/plan.service';
import { parse } from '../utils/errors';
import { planParams } from '../validators/plan.validator';
import { send } from '../views/envelope';
import { activityView, planView } from '../views/plan.view';

const planId = (req: Request) => parse(planParams, req.params).planId;

/** Starts building; poll show (or current) until status is "ready". */
export async function createInitial(req: Request, res: Response) {
  send(req, res, planView(await plans.requestPlan(userId(req))), 202);
}

export async function current(req: Request, res: Response) {
  const p = await plans.currentPlan(userId(req));
  send(req, res, p ? planView(p) : null);
}

export async function history(req: Request, res: Response) {
  send(req, res, (await plans.planHistory(userId(req))).map(planView));
}

export async function show(req: Request, res: Response) {
  send(req, res, planView(await plans.getPlan(userId(req), planId(req))));
}

export async function activities(req: Request, res: Response) {
  send(req, res, (await plans.activities(userId(req), planId(req))).map(activityView));
}

/** Rebuilds from the learner's current level and schedule as a new version. */
export async function recalculate(req: Request, res: Response) {
  const id = userId(req);
  await plans.getPlan(id, planId(req));
  send(req, res, planView(await plans.requestPlan(id)), 202);
}

export async function confirm(req: Request, res: Response) {
  send(req, res, planView(await plans.confirm(userId(req), planId(req))));
}
