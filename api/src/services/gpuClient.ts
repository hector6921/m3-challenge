import fetch, { type RequestInit } from 'node-fetch';

const GPU_PORT = process.env.GPU_PORT || '8000';
const GPU_HOST = process.env.GPU_URL;

function resolveGpuUrl(): string {
  if (!GPU_HOST) {
    throw new Error('GPU_URL env var is required to call the GPU stub');
  }
  const hasProtocol = GPU_HOST.startsWith('http://') || GPU_HOST.startsWith('https://');
  if (hasProtocol) {
    return GPU_HOST;
  }
  return `http://${GPU_HOST}:${GPU_PORT}`;
}

async function fetchWithTimeout(url: string, init: RequestInit | undefined, timeoutMs: number) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    return await fetch(url, { ...init, signal: controller.signal });
  } finally {
    clearTimeout(timer);
  }
}

export async function runGpuCompute(payload: Record<string, unknown>) {
  const baseUrl = resolveGpuUrl();
  const endpoint = `${baseUrl.replace(/\/$/, '')}/compute`;

  const res = await fetchWithTimeout(
    endpoint,
    {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(payload),
    },
    60_000,
  );

  if (!res.ok) {
    const text = await res.text().catch(() => '');
    throw new Error(`GPU stub returned ${res.status}: ${text}`);
  }

  return res.json();
}

export async function healthCheckGpu() {
  const baseUrl = resolveGpuUrl();
  const endpoint = `${baseUrl.replace(/\/$/, '')}/health`;
  const res = await fetchWithTimeout(endpoint, undefined, 10_000);
  if (!res.ok) {
    throw new Error(`GPU health check failed with ${res.status}`);
  }
  return res.json();
}
