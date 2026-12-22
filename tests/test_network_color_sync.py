from __future__ import annotations

import queue
import shutil
import socket
import subprocess
import threading
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def main() -> None:
    godot = shutil.which("godot")
    if not godot:
        raise RuntimeError("Godot 4 executable is not on PATH")
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]

    project_path = ROOT.as_posix()
    host = subprocess.Popen(
        [godot, "--headless", "--path", project_path, "--script", "res://tests/network_sync_host.gd", "--", str(port)],
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        bufsize=1,
    )
    lines: list[str] = []
    ready = threading.Event()
    output_queue: queue.Queue[str | None] = queue.Queue()

    def read_host() -> None:
        assert host.stdout is not None
        for line in host.stdout:
            lines.append(line)
            output_queue.put(line)
            if "READY" in line:
                ready.set()
        output_queue.put(None)

    reader = threading.Thread(target=read_host, daemon=True)
    reader.start()
    if not ready.wait(12):
        host.kill()
        host.wait(timeout=5)
        raise RuntimeError("network host did not become ready:\n" + "".join(lines))

    client = subprocess.run(
        [godot, "--headless", "--path", project_path, "--script", "res://tests/network_sync_client.gd", "--", str(port)],
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        timeout=12,
        check=False,
    )
    try:
        host_code = host.wait(timeout=12)
    except subprocess.TimeoutExpired:
        host.kill()
        host_code = host.wait(timeout=5)
    reader.join(timeout=2)
    host_output = "".join(lines)
    print("--- host ---")
    print(host_output, end="")
    print("--- client ---")
    print(client.stdout, end="")
    if host_code != 0:
        raise AssertionError(f"host integration test exited {host_code}")
    if client.returncode != 0:
        raise AssertionError(f"client integration test exited {client.returncode}")
    if "PASS: host received guest paint profile" not in host_output:
        raise AssertionError("host did not confirm the remote paint profile")
    if "PASS: client received host and local paint profiles" not in client.stdout:
        raise AssertionError("client did not confirm the synchronized roster")
    print("PASS: LAN host/join synchronizes both paint profiles")


if __name__ == "__main__":
    main()
