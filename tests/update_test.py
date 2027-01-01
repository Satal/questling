"""Updates an installed old version to a new one, as a grown-up's button press would, and checks what is there afterwards.

python tests/update_test.py <installed program> <old version> <new installer file> <new version>
A small web server on this computer stands in for GitHub.
"""
import functools, hashlib, http.server, json, os, pathlib, re, subprocess, sys, tempfile, threading, time

program, old, new_file, new = sys.argv[1:]
new_file = pathlib.Path(new_file).resolve()
work = pathlib.Path(tempfile.mkdtemp())


def run(*args, wait=90, until=None):
    """Runs the game until it closes, or until it says something, and gives back its log."""
    log = work / "log.txt"
    log.unlink(missing_ok=True)
    said = lambda: log.read_text(encoding="utf-8", errors="replace") if log.exists() else ""
    game = subprocess.Popen([program, "--headless", "--log-file", str(log), "--", *args])
    end = time.time() + wait
    while game.poll() is None and time.time() < end:
        # Once it has said that an update failed, it is not going to close.
        if "Update: " in said():
            break
        time.sleep(0.2)
    if game.poll() is None:
        if not until or until not in said():
            # Say what it was doing, or there is no way to tell from here.
            print(said())
            if os.name != "nt":
                subprocess.run(["ps", "-axo", "pid,ppid,command"] if sys.platform == "darwin" else ["ps", "-ef"], check=False)
        game.kill()
        game.wait()
    return said()


def version():
    found = re.search(r"^Questling ([\d.]+)", run("--version"), re.M)
    return found.group(1) if found else None


def serve(digest):
    class Handler(http.server.SimpleHTTPRequestHandler):
        def do_GET(self):
            if self.path != "/latest.json":
                return super().do_GET()
            here = f"http://127.0.0.1:{self.server.server_port}/"
            body = json.dumps({"tag_name": "v" + new, "assets": [{
                "name": new_file.name, "browser_download_url": here + new_file.name,
                "digest": "sha256:" + digest, "size": new_file.stat().st_size}]}).encode()
            self.send_response(200)
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *args):
            pass

    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Handler, directory=new_file.parent))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return f"--updates-from=http://127.0.0.1:{server.server_port}/"


def windows_done():
    import winreg
    path = r"Software\Microsoft\Windows\CurrentVersion\Uninstall\{6B0E6E0B-3C5D-4C0B-9B2E-5B6A7E1F4C21}_is1"
    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, path) as key:
        return winreg.QueryValueEx(key, "DisplayVersion")[0] == new


assert version() == old, f"expected {old} to be installed, found {version()}"

# A damaged file must never be installed, and the game stays open afterwards.
log = run(serve("0" * 64), "--update-now", until="The update arrived damaged.")
assert "The update arrived damaged." in log, "the damaged update was never looked at"
assert version() == old, "a damaged update was installed"
print("ok    a damaged update is refused")

print(run(serve(hashlib.sha256(new_file.read_bytes()).hexdigest()), "--update-now"))
if os.name == "nt":
    # The installer works on by itself after the game has closed.
    for _ in range(90):
        if windows_done():
            break
        time.sleep(1)
    time.sleep(5)
    subprocess.run(["taskkill", "/F", "/IM", "Questling.exe"], check=False)
    time.sleep(1)
got = version()
assert got == new, f"expected {new} after updating, found {got}"
print(f"ok    {old} updated itself to {new}")
