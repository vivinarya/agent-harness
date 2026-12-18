---
name: colab-l4-boot
description: Boot Google Colab L4 llama-server from Drive to NVMe with parallel slots, verify loopback health, and confirm clean teardown.
---

# Colab L4 Boot & Verification

Manages ephemeral Google Colab Pro L4 runtimes (`Qwen4-35B-A3B`) over SSH port forwarding:
- Primary executor (`colab/exec`): `127.0.0.1:11435` (`harness-l4`)
- Optional private critic (`colab/critic`): `127.0.0.1:11436` (`harness-l4-critic`, via `--critic`)

## 1. Drive -> NVMe Boot Flow

`./scripts/colab-job.sh` performs the following sequence:

1. Loads `.env` without printing values (caller-supplied env vars take precedence).
2. Reuses `$COLAB_SESSION` (`harness-l4`, or `harness-l4-critic` with `--critic`) or provisions `colab new -s "$SESSION" --gpu L4`.
3. Mounts Google Drive at `/content/drive`.
4. Runs `scripts/colab_boot.py` via `colab exec`:
   - Copies `$COLAB_DRIVE_GGUF` to `/content/qwen4-35b-a3b.gguf` (local NVMe) if not already staged.
   - Builds `llama-server` with `-DGGML_CUDA=ON` if missing.
   - Launches `llama-server` detached on `127.0.0.1:11435` with `--ctx-size ${COLAB_CTX_SIZE:-65536} --parallel ${COLAB_PARALLEL:-2} -ngl 99 -ctk q8_0 -ctv q8_0 --jinja`.
   - Per-slot context equals `COLAB_CTX_SIZE / COLAB_PARALLEL` (`65536 / 2 = 32768`).
5. Opens SSH tunnel `127.0.0.1:<local_port> -> 127.0.0.1:11435` and polls `/v1/models`.

## 2. Health Checks

Verify the Colab executor endpoint and server health:

```bash
curl -fsS http://127.0.0.1:11435/v1/models
curl -fsS http://127.0.0.1:11435/health
```

(If `/slots` inspection is needed, add `--slots` to `llama-server` flags in `scripts/colab_boot.py`.)

If running the optional private critic session (`./scripts/colab-job.sh --critic`):

```bash
curl -fsS http://127.0.0.1:11436/v1/models
```

## 3. Teardown Verification

When `colab-job.sh` exits (with `KEEP_ALIVE=0`), confirm the VM is stopped and the local tunnel is closed:

```bash
# Session should no longer appear as running
colab sessions

# Tunneled port should fail closed
curl -fsS -m 2 http://127.0.0.1:11435/v1/models || echo "Colab tunnel closed"
```
