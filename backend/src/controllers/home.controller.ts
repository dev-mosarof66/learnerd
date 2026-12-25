import type { Request, Response } from 'express';
import { userId } from '../middlewares/authenticate';
import { homeRecommendations } from '../services/recommendation.service';
import { send } from '../views/envelope';
import { recommendationsView } from '../views/home.view';

/** What to do next: skill snapshot plus up to four suggestions. */
export async function recommendations(req: Request, res: Response) {
  send(req, res, recommendationsView(await homeRecommendations(userId(req))));
}
