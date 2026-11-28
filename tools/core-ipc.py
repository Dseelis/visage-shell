"""Local request transport for visage-core. Messages are newline-delimited JSON."""
import json
import os
from pathlib import Path
import socket
import socketserver
import struct
import sys

MAX_MESSAGE = 128 * 1024


def socket_path():
    return Path(os.environ["XDG_RUNTIME_DIR"]) / "visage-core.sock"


class Handler(socketserver.StreamRequestHandler):
    def handle(self):
        self.request.settimeout(15)
        try:
            credentials = self.request.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12)
            if struct.unpack("3i", credentials)[1] != os.getuid():
                return
            line = self.rfile.readline(MAX_MESSAGE + 1)
            if not line.endswith(b"\n") or len(line) > MAX_MESSAGE:
                raise ValueError("Invalid request size")
            request = json.loads(line)
            args = request["args"]
            if (request.get("version") != 1 or not isinstance(args, list) or len(args) > 64
                    or not all(isinstance(value, str) for value in args)):
                raise ValueError("Invalid request")
            response = {"result": self.server.dispatch(request["method"], args)}
        except Exception as error:
            response = {"error": str(error)}
        self.wfile.write(json.dumps(response, ensure_ascii=False).encode() + b"\n")


class Server(socketserver.ThreadingUnixStreamServer):
    daemon_threads = True

    def __init__(self, dispatch):
        self.path = socket_path()
        self.path.unlink(missing_ok=True)
        self.dispatch = dispatch
        super().__init__(str(self.path), Handler)
        self.path.chmod(0o600)


def call(method, args):
    with socket.socket(socket.AF_UNIX) as connection:
        connection.settimeout(45)
        connection.connect(str(socket_path()))
        connection.sendall(json.dumps({"version": 1, "method": method, "args": args}).encode() + b"\n")
        with connection.makefile("rb") as response:
            return json.loads(response.readline())


if __name__ == "__main__":
    try:
        method, *args = sys.argv[1:]
        reply = call(method, args)
        if "error" in reply:
            sys.exit(reply["error"])
        print(json.dumps(reply["result"], ensure_ascii=False))
    except (OSError, ValueError, KeyError) as error:
        sys.exit(str(error))
