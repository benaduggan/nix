"""Exercise the notifier against a loopback-only fake ntfy server."""

import os
from pathlib import Path
import subprocess
import tempfile
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from threading import Thread


class NtfyHandler(BaseHTTPRequestHandler):
    requests = []
    response = 200

    def do_POST(self):
        payload = self.rfile.read(int(self.headers["Content-Length"])).decode()
        self.requests.append((self.path, self.headers.get("Authorization"), payload))
        self.send_response(self.response)
        self.end_headers()

    def log_message(self, *_args):
        pass


script = Path(__file__).with_name("obsidian-autocommit-notify.sh")
with tempfile.TemporaryDirectory() as work, ThreadingHTTPServer(
    ("127.0.0.1", 0), NtfyHandler
) as server:
    thread = Thread(target=server.serve_forever, daemon=True)
    thread.start()
    try:
        credential_dir = Path(work, "credentials")
        state_dir = Path(work, "state")
        credential_dir.mkdir()
        state_dir.mkdir()
        credential = credential_dir / "ntfy"
        stamp = state_dir / "last-success"
        url = f"http://127.0.0.1:{server.server_port}"
        env = dict(os.environ, CREDENTIALS_DIRECTORY=str(credential_dir), STATE_DIRECTORY=str(state_dir))

        def call():
            return subprocess.run(
                ["bash", str(script), url], env=env, capture_output=True, text=True, timeout=15
            )

        # Invalid credentials must not cause a request.
        for invalid in ("", "test-topic\ninvalid\n", "bad/route\ntk_synthetic\n"):
            credential.write_text(invalid)
            result = call()
            assert result.returncode != 0 and not NtfyHandler.requests
            assert "Invalid ntfy credential" in result.stderr

        credential.write_text("test-topic\ntk_synthetic\n")
        # An HTTP error does not arm the cooldown.
        NtfyHandler.response = 403
        result = call()
        assert result.returncode != 0 and not stamp.exists()
        assert "tk_synthetic" not in result.stdout + result.stderr

        NtfyHandler.response = 200
        result = call()
        assert result.returncode == 0 and stamp.exists()
        path, authorization, payload = NtfyHandler.requests[-1]
        assert path == "/test-topic"
        assert authorization == "Bearer tk_synthetic"
        assert "journalctl -u obsidian-autocommit.service" in payload

        # Recent successful alert suppresses the next request; expiry permits a new one.
        assert call().returncode == 0 and len(NtfyHandler.requests) == 2
        os.utime(stamp, (0, 0))
        assert call().returncode == 0 and len(NtfyHandler.requests) == 3
    finally:
        server.shutdown()
        thread.join()

print("ntfy alert: invalid credential, successful delivery, cooldown, expiry, and retry passed.")
