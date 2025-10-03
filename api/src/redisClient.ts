import { Redis } from 'ioredis';

const host = process.env.REDIS_HOST || '127.0.0.1';
export const redis = new Redis({ host, port: 6379 });
