"""Invoke the Linux host from Linux or Windows, preserving argument boundaries."""
import os
from pathlib import Path
import subprocess


def linux_path(path):
    path = str(Path(path).resolve())
    if os.name == "nt":
        return subprocess.check_output(["wsl", "-e", "wslpath", "-a", path], text=True).strip()
    return path


def invoke_host(env_file, data, *options, model=""):
    script = Path(__file__).resolve().parent / "personalizer_llm/run.sh"
    cmd = ["wsl", "-e"] if os.name == "nt" else []
    cmd.extend(["env", *([f"JIUWEN_MODEL={model}"] if model else []),
                "bash", linux_path(script), linux_path(env_file), linux_path(data), *options])
    return subprocess.call(cmd)
