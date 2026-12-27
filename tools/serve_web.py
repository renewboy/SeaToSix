"""Serve this game's Web export with byte-range playback and seeking."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import argparse
import re


class WebServer(ThreadingHTTPServer):
    request_queue_size = 128


class GameFiles(SimpleHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    extensions_map = {**SimpleHTTPRequestHandler.extensions_map, ".txt": "text/plain; charset=utf-8"}

    def send_head(self):
        self.remaining = None
        path = Path(self.translate_path(self.path))
        if path.suffix.lower() not in {'.mp4', '.mp3', '.wav'} or not path.is_file():
            return super().send_head()
        size = path.stat().st_size
        interval = re.fullmatch(r"bytes=(\d*)-(\d*)", self.headers.get("Range", ""))
        start, end = 0, size - 1
        if interval:
            first, last = interval.groups()
            if first:
                start = int(first)
                if last:
                    end = min(end, int(last))
            elif last:
                start = max(0, size - int(last))
            if start > end:
                self.send_response(416)
                self.send_header("Content-Range", f"bytes */{size}")
                self.send_header("Content-Length", "0")
                self.end_headers()
                return None
        self.remaining = end - start + 1
        self.send_response(206 if interval else 200)
        if interval:
            self.send_header("Content-Range", f"bytes {start}-{end}/{size}")
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Content-Length", str(self.remaining))
        self.send_header("Content-Type", self.guess_type(str(path)))
        self.end_headers()
        source = path.open("rb")
        source.seek(start)
        return source

    def copyfile(self, source, outputfile):
        if self.remaining is None:
            return super().copyfile(source, outputfile)
        while self.remaining:
            part = source.read(min(256 * 1024, self.remaining))
            if not part:
                break
            outputfile.write(part)
            self.remaining -= len(part)

    def handle(self):
        try:
            super().handle()
        except (BrokenPipeError, ConnectionResetError):
            # Browsers cancel the previous byte range on seek or close.
            pass


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--bind", default="127.0.0.1")
    cli.add_argument("--port", type=int, default=18476)
    args = cli.parse_args()
    directory = Path(__file__).resolve().parents[1] / "export/web"
    with WebServer((args.bind, args.port), partial(GameFiles, directory=str(directory))) as server:
        print(f"http://{args.bind}:{server.server_port}/", flush=True)
        server.serve_forever()
