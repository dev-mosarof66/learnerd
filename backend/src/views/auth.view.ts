import type { LinkedAccount, User } from '../models';
import type { TokenPair } from '../services/token.service';

export const tokenView = (p: TokenPair & { isNew?: boolean }) => ({
  accessToken: p.accessToken,
  refreshToken: p.refreshToken,
  expiresIn: p.expiresIn,
  user: p.user,
  ...(p.isNew === undefined ? {} : { isNew: p.isNew }),
});

export const accountView = ({ user, accounts }: { user: User; accounts: LinkedAccount[] }) => ({
  id: user.id,
  status: user.status,
  createdAt: user.createdAt,
  accounts: accounts.map((a) => ({ provider: a.provider, email: a.email, phone: a.provider === 'phone' ? a.subject : null })),
});

export const otpSentView = (r: { expiresIn: number; resendIn: number }) => ({ expiresIn: r.expiresIn, resendIn: r.resendIn });
