"""A local proxy for the test runs: refuses GitHub, passes every other host on without reading it.
usage: nogithub_proxy.py <log file>   (prints its port, serves until it is killed)"""
import asyncio, re, sys
CLOSED = re.compile(r"(^|\.)(github\.com|githubusercontent\.com|githubassets\.com|github\.io|github\.dev|githubcopilot\.com|gitclone\.com|deepwiki\.com|sourcegraph\.com)$", re.I)
log = open(sys.argv[1], "a", buffering=1)

async def pipe(r, w):
    try:
        while data := await r.read(65536):
            w.write(data); await w.drain()
    except (ConnectionError, asyncio.CancelledError): pass
    finally:
        try: w.close()
        except Exception: pass

async def serve(r, w):
    try:
        head = await asyncio.wait_for(r.readuntil(b"\r\n\r\n"), 30)
    except Exception:
        w.close(); return
    line = head.split(b"\r\n", 1)[0].decode("latin1").split()
    if len(line) < 2: w.close(); return
    method, target = line[0], line[1]
    if method == "CONNECT": host, _, port = target.rpartition(":")
    else:
        m = re.match(r"http://([^/:]+)(?::(\d+))?(/.*)?$", target)
        if not m: w.write(b"HTTP/1.1 400 Bad Request\r\n\r\n"); await w.drain(); w.close(); return
        host, port = m.group(1), m.group(2) or "80"
    if CLOSED.search(host.strip("[]")):
        log.write(f"refused {method} {host}\n")
        w.write(b"HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"); await w.drain(); w.close(); return
    try: ur, uw = await asyncio.wait_for(asyncio.open_connection(host.strip("[]"), int(port)), 30)
    except Exception as e:
        log.write(f"failed {method} {host}: {type(e).__name__}\n")
        w.write(b"HTTP/1.1 502 Bad Gateway\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"); await w.drain(); w.close(); return
    log.write(f"passed {method} {host}\n")
    if method == "CONNECT": w.write(b"HTTP/1.1 200 Connection Established\r\n\r\n"); await w.drain()
    else: uw.write(head.replace(target.encode(), (re.sub(r"^http://[^/]+", "", target) or "/").encode(), 1)); await uw.drain()
    await asyncio.gather(pipe(r, uw), pipe(ur, w))

async def main():
    s = await asyncio.start_server(serve, "127.0.0.1", 0)
    print(s.sockets[0].getsockname()[1], flush=True)
    async with s: await s.serve_forever()
asyncio.run(main())
