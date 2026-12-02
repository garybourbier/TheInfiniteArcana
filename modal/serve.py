"""Private-key-protected vLLM endpoint for the local Qwen Code agent.

Run with `modal serve modal/serve.py` while working, then stop it when done.
The model endpoint is public at the HTTP layer; vLLM requires the secret API
key on every API request. Never remove that key guard.
"""

import os
import subprocess

import modal

MODEL_ID = "Qwen/Qwen3-Coder-30B-A3B-Instruct-FP8"
PORT = 8000

app = modal.App("infinite-arcana-qwen-coder")

model_image = (
    modal.Image.debian_slim(python_version="3.12")
    .uv_pip_install("vllm==0.21.0", "transformers==5.8.1")
)
hf_cache = modal.Volume.from_name("infinite-arcana-hf-cache", create_if_missing=True)


@app.server(
    image=model_image,
    gpu="L40S",
    scaledown_window=180,
    startup_timeout=900,
    max_containers=1,
    volumes={"/root/.cache/huggingface": hf_cache},
    secrets=[modal.Secret.from_name("infinite-arcana-model-auth")],
    port=PORT,
    unauthenticated=True,
)
class CodingModel:
    @modal.enter()
    def start(self):
        api_key = os.environ["MODEL_API_KEY"]
        command = [
            "vllm",
            "serve",
            MODEL_ID,
            "--host",
            "0.0.0.0",
            "--port",
            str(PORT),
            "--served-model-name",
            MODEL_ID,
            "--max-model-len",
            "32768",
            "--gpu-memory-utilization",
            "0.90",
            "--enable-auto-tool-choice",
            "--tool-call-parser",
            "qwen3_coder",
            "--api-key",
            api_key,
        ]
        self.process = subprocess.Popen(command)

    @modal.exit()
    def stop(self):
        if self.process.poll() is None:
            self.process.terminate()

