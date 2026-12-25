import type { Notification } from '../models';

export const inboxView = ({ items, unread }: { items: Notification[]; unread: number }) => ({
  unread,
  items: items.map((n) => ({ id: n.id, type: n.type, title: n.title, body: n.body, read: n.readAt !== null, createdAt: n.createdAt })),
});
