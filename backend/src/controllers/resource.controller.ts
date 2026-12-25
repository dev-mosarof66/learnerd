import type { Request, Response } from 'express';
import { userId } from '../middlewares/authenticate';
import { listMistakes, listPhrases, listWords, resourcesOverview, setSaved } from '../services/resource.service';
import { parse } from '../utils/errors';
import { phrasesQuery, savedParams, wordsQuery } from '../validators/resource.validator';
import { send } from '../views/envelope';
import { mistakeView, overviewView, phraseView, wordView } from '../views/resource.view';

/** Lists carry their size in meta. */
const sendList = (req: Request, res: Response, data: unknown[]) => send(req, res, data, 200, { total: data.length });

/** Today's word and phrase, picks from the recommendation engine, and counts. */
export async function overview(req: Request, res: Response) {
  send(req, res, overviewView(await resourcesOverview(userId(req))));
}

export async function words(req: Request, res: Response) {
  const q = parse(wordsQuery, req.query);
  sendList(req, res, (await listWords(userId(req), q)).map(wordView));
}

export async function phrases(req: Request, res: Response) {
  const q = parse(phrasesQuery, req.query);
  sendList(req, res, (await listPhrases(userId(req), q)).map(phraseView));
}

export async function save(req: Request, res: Response) {
  const { id } = parse(savedParams, req.params);
  await setSaved(userId(req), id, true);
  send(req, res, { id, saved: true });
}

export async function unsave(req: Request, res: Response) {
  const { id } = parse(savedParams, req.params);
  await setSaved(userId(req), id, false);
  send(req, res, { id, saved: false });
}

/** Past corrections, newest first, for Review mistakes. */
export async function mistakes(req: Request, res: Response) {
  sendList(req, res, (await listMistakes(userId(req))).map(mistakeView));
}
