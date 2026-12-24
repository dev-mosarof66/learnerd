import { createServer, type Server } from 'node:http';
import type { Express } from 'express';
import { env } from './config/env';

/**
 * The HTTP server with connection limits, so slow or idle clients
 * (slowloris) and connection floods can't exhaust the process.
 */
export function createHttpServer(app: Express): Server {
  const server = createServer(
    {
      // Whole headers must arrive within this time, and a whole request within requestTimeout.
      headersTimeout: env.HEADERS_TIMEOUT_MS,
      requestTimeout: Math.max(env.REQUEST_TIMEOUT_MS * 2, env.HEADERS_TIMEOUT_MS + 1000),
      // How often those timeouts are enforced.
      connectionsCheckingInterval: Math.min(1000, env.HEADERS_TIMEOUT_MS),
      maxHeaderSize: 16 * 1024,
    },
    app,
  );
  // Longer than a load balancer's idle timeout (60 s), so it never reuses a closed socket.
  server.keepAliveTimeout = env.KEEP_ALIVE_TIMEOUT_MS;
  server.maxConnections = env.MAX_CONNECTIONS;
  server.maxRequestsPerSocket = 1000;

  // headersTimeout only starts once bytes arrive: also drop sockets that connect and stay silent.
  server.on('connection', (socket) => socket.setTimeout(env.HEADERS_TIMEOUT_MS, () => socket.destroy()));
  // Once a request is in, the request timeouts take over (and keepAliveTimeout between requests).
  server.on('request', (req) => req.socket.setTimeout(0));
  return server;
}
