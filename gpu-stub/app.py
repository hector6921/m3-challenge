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