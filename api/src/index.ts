// src/index.ts
import Fastify from 'fastify';
import type { FastifyPluginAsync } from 'fastify';
import type { FastifySocketioOptions } from 'fastify-socket.io';
import cors from '@fastify/cors';
import { runGpuCompute } from './services/gpuClient.js';
import type { Server as IOServer } from 'socket.io';

declare module 'fastify' {
  interface FastifyInstance {
    io: IOServer;
  }
}

const app = Fastify({
  logger: true,
});

async function start() {
  const { default: fastifyIO } = (await import('fastify-socket.io')) as unknown as {
    default: FastifyPluginAsync<FastifySocketioOptions>;
  };
  await app.register(fastifyIO, {
    cors: { origin: '*' },
  });

  const allowedOrigins = process.env.CORS_ORIGIN
    ? process.env.CORS_ORIGIN.split(',').map((value) => value.trim()).filter(Boolean)
    : ['http://localhost:5173'];

  await app.register(cors, {
    origin: allowedOrigins,
    credentials: true,
  });

  app.io.on('connection', (socket) => {
    app.log.info({ id: socket.id }, 'socket connected');
    socket.on('ping', () => socket.emit('pong'));
  });

  app.get('/health', async () => ({ ok: true }));
  app.options('/compute', async (request, reply) => {
    reply
      .header('Access-Control-Allow-Origin', allowedOrigins)
      .header('Access-Control-Allow-Methods', 'POST, OPTIONS')
      .header('Access-Control-Allow-Headers', 'Content-Type, Authorization')
      .code(204)
      .send();
  });

  app.post('/compute', async (request, reply) => {
    try {
      const payload = (request.body && typeof request.body === 'object') ? request.body : {};
      const result = await runGpuCompute(payload as Record<string, unknown>);
      return reply.send(result);
    } catch (err) {
      app.log.error({ err }, 'GPU compute failed');
      return reply.code(502).send({ ok: false, error: 'GPU compute failed' });
    }
  });

  const port = Number(process.env.PORT || 8080);
  const host = '0.0.0.0';

  try {
    await app.listen({ port, host });
    app.log.info('API listening on http://' + host + ':' + port);
  } catch (err) {
    app.log.error(err, 'Failed to start');
    process.exit(1);
  }
}

start();

