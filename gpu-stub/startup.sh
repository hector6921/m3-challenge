#!/usr/bin/env bash
set -euo pipefail

apt-get update -y
apt-get install -y python3-pip python3-venv

APP_DIR=/opt/gpu-app
VENV_PATH="$APP_DIR/venv"

mkdir -p "$APP_DIR"
python3 -m venv "$VENV_PATH"

"$VENV_PATH/bin/pip" install --upgrade pip
"$VENV_PATH/bin/pip" install fastapi uvicorn numpy

cat >"$APP_DIR/app.py" <<'PY'
from time import perf_counter
from typing import Optional

import numpy as np
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

app = FastAPI(title="GPU Stub", description="Simulated GPU matrix multiplication service")


class ComputeRequest(BaseModel):
  size: int = Field(256, ge=1, le=2048, description="Square matrix dimension")
  seed: Optional[int] = Field(None, description="Optional RNG seed for reproducibility")


@app.post("/compute")
async def compute(payload: ComputeRequest):
  try:
    rng = np.random.default_rng(payload.seed)
    a = rng.random((payload.size, payload.size), dtype=np.float32)
    b = rng.random((payload.size, payload.size), dtype=np.float32)
  except Exception as err:
    raise HTTPException(status_code=400, detail=f"Failed to prepare matrices: {err}") from err

  start = perf_counter()
  result = a @ b
  duration_ms = (perf_counter() - start) * 1000

  checksum = float(np.sum(result))

  return {
    "ok": True,
    "size": payload.size,
    "duration_ms": round(duration_ms, 3),
    "checksum": checksum,
  }


@app.get("/health")
async def health():
  return {"ok": True}
PY

nohup "$VENV_PATH/bin/uvicorn" app:app --host 0.0.0.0 --port 8000 --app-dir "$APP_DIR" >/var/log/gpu-stub.log 2>&1 &
