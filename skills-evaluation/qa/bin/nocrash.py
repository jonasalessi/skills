"""Runs a command without the crash handler that it would inherit from the terminal's VS Code.
Usage: python3 -I nocrash.py <command> [args]   |   python3 -I nocrash.py --show
macOS passes the exception ports of a process on to its children, so a crash of a test program would
otherwise be written, and uploaded, by the crash reporter of the user's VS Code."""
import ctypes, os, sys
lib = ctypes.CDLL(None); task = ctypes.c_uint.in_dll(lib, "mach_task_self_").value
ALL = sum(1 << n for n in range(1, 14))
def handlers():
    masks, ports, behaviors, flavors = ((ctypes.c_uint * 32)() for _ in range(4)); count = ctypes.c_uint(32)
    r = lib.task_get_exception_ports(task, ALL, masks, ctypes.byref(count), ports, behaviors, flavors)
    return r, [(hex(masks[i]), ports[i] != 0) for i in range(count.value) if ports[i] != 0]
if sys.argv[1:] == ["--show"]: print("inherited handlers:", handlers()[1] or "none"); sys.exit(0)
for flavor in (5, 13, 0):  # THREAD_STATE_NONE is 5 on Apple silicon and 13 on Intel
    r = lib.task_set_exception_ports(task, ALL, 0, ctypes.c_int(0x80000001 - (1 << 32)), flavor)
    if r == 0: break
if r != 0 or handlers()[1]: sys.exit(f"nocrash: could not remove the inherited crash handler ({r})")
for n in ("CLAUDE_CODE_MESSAGING_TOKEN", "VSCODE_GIT_ASKPASS_MAIN", "VSCODE_GIT_ASKPASS_NODE", "VSCODE_GIT_ASKPASS_EXTRA_ARGS", "GIT_ASKPASS", "VSCODE_GIT_IPC_HANDLE", "STARSHIP_SESSION_KEY"): os.environ.pop(n, None)
os.execvp(sys.argv[1], sys.argv[1:])
