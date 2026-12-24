import type { Request, Response } from 'express';
import { userId } from '../middlewares/authenticate';
import { getAccount, signIn, startGuest, startPhone, verifyPhone } from '../services/auth.service';
import { verifyApple, verifyGoogle } from '../services/identity-provider.service';
import { logout as endSession, refresh as rotate } from '../services/token.service';
import { parse } from '../utils/errors';
import { guestBody, phoneStartBody, phoneVerifyBody, refreshBody, ssoBody } from '../validators/auth.validator';
import { accountView, otpSentView, tokenView } from '../views/auth.view';
import { noContent, send } from '../views/envelope';

const ua = (req: Request) => req.get('user-agent');

export async function guest(req: Request, res: Response) {
  const body = parse(guestBody, req.body ?? {});
  send(req, res, tokenView(await startGuest(body, ua(req))), 201);
}

export async function google(req: Request, res: Response) {
  const body = parse(ssoBody, req.body);
  const id = await verifyGoogle(body.idToken);
  send(req, res, tokenView(await signIn('google', id.subject, id.email, body.guestToken, ua(req))));
}

export async function apple(req: Request, res: Response) {
  const body = parse(ssoBody, req.body);
  const id = await verifyApple(body.idToken);
  send(req, res, tokenView(await signIn('apple', id.subject, id.email, body.guestToken, ua(req))));
}

export async function phoneStart(req: Request, res: Response) {
  const body = parse(phoneStartBody, req.body);
  send(req, res, otpSentView(await startPhone(body.phone)), 202);
}

export async function phoneVerify(req: Request, res: Response) {
  const body = parse(phoneVerifyBody, req.body);
  await verifyPhone(body.phone, body.code);
  send(req, res, tokenView(await signIn('phone', body.phone, null, body.guestToken, ua(req))));
}

export async function refresh(req: Request, res: Response) {
  const body = parse(refreshBody, req.body);
  send(req, res, tokenView(await rotate(body.refreshToken, ua(req))));
}

export async function logout(req: Request, res: Response) {
  const body = parse(refreshBody, req.body);
  await endSession(body.refreshToken);
  noContent(res);
}

export async function me(req: Request, res: Response) {
  send(req, res, accountView(await getAccount(userId(req))));
}
