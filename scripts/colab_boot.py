#!/usr/bin/env python3
"""Bootstrap and launch llama-server on Google Colab L4."""

import os
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request

PORT = 11435
MODEL_DST = "/content/qwen4-35b-a3b.gguf"
LLAMA_DIR = "/content/llama.cpp"
SERVER_BIN = os.path.join(LLAMA_DIR, "build", "bin", "llama-server")
LOG_PATH = "/content/llama-server.log"
DEFAULT_DRIVE_GGUF = "/content/drive/MyDrive/models/Qwen4-35B-A3B-Q4_K_M.gguf"


def env_int(name, default):
    """Parse a positive integer environment variable or exit with code 2."""
    raw = os.environ.get(name)
    if raw is None or raw == "":
        return default
    try:
        val = int(raw)
    except ValueError:
        print(f"ERROR: {name} must be a positive integer", file=sys.stderr)
        sys.exit(2)
    if val <= 0:
        print(f"ERROR: {name} must be a positive integer", file=sys.stderr)
        sys.exit(2)
    return val


def already_running():
    """Return True if llama-server is already serving /v1/models on PORT."""
    url = f"http://127.0.0.1:{PORT}/v1/models"
    try:
        with urllib.request.urlopen(url, timeout=3) as resp:
            return resp.status == 200
    except (urllib.error.URLError, TimeoutError, OSError):
        return False


def stage_model(drive_gguf):
    """Copy GGUF from Google Drive to local NVMe if not already present."""
    if os.path.exists(MODEL_DST) and os.path.getsize(MODEL_DST) > 0:
        return
    if not os.path.exists(drive_gguf):
        print(
            f"ERROR: GGUF not found at {drive_gguf} (mount Drive or set COLAB_DRIVE_GGUF)",
            file=sys.stderr,
        )
        sys.exit(2)
    part_path = MODEL_DST + ".part"
    shutil.copyfile(drive_gguf, part_path)
    os.replace(part_path, MODEL_DST)


def build_server():
    """Clone and compile llama-server with CUDA support if binary is missing."""
    if os.path.exists(SERVER_BIN):
        return
    try:
        if not os.path.exists(LLAMA_DIR):
            subprocess.run(
                [
                    "git",
                    "clone",
                    "--depth",
                    "1",
                    "https://github.com/ggml-org/llama.cpp",
                    LLAMA_DIR,
                ],
                check=True,
            )
        subprocess.run(
            [
                "cmake",
                "-S",
                LLAMA_DIR,
                "-B",
                os.path.join(LLAMA_DIR, "build"),
                "-DGGML_CUDA=ON",
                "-DCMAKE_BUILD_TYPE=Release",
            ],
            check=True,
        )
        jobs = str(os.cpu_count() or 4)
        subprocess.run(
            [
                "cmake",
                "--build",
                os.path.join(LLAMA_DIR, "build"),
                "--config",
                "Release",
                "-j",
                jobs,
                "--target",
                "llama-server",
            ],
            check=True,
        )
    except subprocess.CalledProcessError as exc:
        print(f"ERROR: llama-server build failed: {exc}", file=sys.stderr)
        sys.exit(3)


def launch(ctx_size, parallel):
    """Start llama-server detached and verify it does not crash immediately."""
    cmd = [
        SERVER_BIN,
        "-m",
        MODEL_DST,
        "--alias",
        "qwen4-35b-a3b",
        "--host",
        "127.0.0.1",
        "--port",
        str(PORT),
        "--ctx-size",
        str(ctx_size),
        "--parallel",
        str(parallel),
        "-ngl",
        "99",
        "-ctk",
        "q8_0",
        "-ctv",
        "q8_0",
        "--jinja",
    ]
    with open(LOG_PATH, "a", encoding="utf-8") as log_file:
        proc = subprocess.Popen(
            cmd,
            stdin=subprocess.DEVNULL,
            stdout=log_file,
            stderr=subprocess.STDOUT,
            start_new_session=True,
            close_fds=True,
        )
    time.sleep(3)
    if proc.poll() is not None:
        try:
            with open(LOG_PATH, "r", encoding="utf-8", errors="replace") as f:
                tail = f.read().splitlines()[-30:]
            print("\n".join(tail), file=sys.stderr)
        except OSError:
            pass
        print(f"ERROR: llama-server exited early with code {proc.returncode}", file=sys.stderr)
        sys.exit(4)
    print(f"STARTED pid={proc.pid} ctx={ctx_size} parallel={parallel} log={LOG_PATH}")


def main():
    if already_running():
        print("ALREADY_RUNNING")
        return
    ctx_size = env_int("COLAB_CTX_SIZE", 65536)
    parallel = env_int("COLAB_PARALLEL", 2)
    drive_gguf = os.environ.get("COLAB_DRIVE_GGUF", DEFAULT_DRIVE_GGUF)
    stage_model(drive_gguf)
    build_server()
    launch(ctx_size, parallel)


if __name__ == "__main__":
    main()
