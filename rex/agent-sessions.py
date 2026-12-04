import fcntl
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile
import time


ROOT = Path.home() / ".local/state/rex/agent-sessions"
MAP = ROOT / "sessions.json"
RESUME = {"claude": "--resume", "codex": "resume", "devin": "--resume"}
OWNED_AGENTS = set(RESUME)
CODEX_COMMANDS = set(
    "agents exec e review login logout mcp plugin app-server remote-control app "
    "completion update doctor sandbox debug apply queue archive delete migrate-rollouts "
    "migrate-nfs-db unarchive cloud exec-server features help".split()
)


def read_map():
    try:
        with MAP.open() as stream:
            entries = json.load(stream)
    except FileNotFoundError:
        return {}
    if not isinstance(entries, dict):
        raise ValueError("Invalid Rex agent session map")
    return entries


def update(pane, entry=None, expected=None):
    ROOT.mkdir(mode=0o700, parents=True, exist_ok=True)
    with (ROOT / "sessions.lock").open("a") as lock:
        deadline = time.monotonic() + 0.4
        while True:
            try:
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                break
            except BlockingIOError:
                if time.monotonic() >= deadline:
                    return
                time.sleep(0.005)
        entries = read_map()
        if expected is not None and entries.get(pane) != expected:
            return False
        if entry is None:
            entries.pop(pane, None)
        else:
            entries[pane] = entry
        with tempfile.NamedTemporaryFile(mode="w", dir=ROOT, delete=False) as stream:
            temporary = Path(stream.name)
            try:
                json.dump(entries, stream, indent=2, sort_keys=True)
                stream.write("\n")
                stream.flush()
                os.fsync(stream.fileno())
                os.replace(temporary, MAP)
            finally:
                temporary.unlink(missing_ok=True)
        return True


def rex_identity(pane):
    bin_dir = os.environ.get("REX_BIN_DIR")
    rex = str(Path(bin_dir) / "rex") if bin_dir else shutil.which("rex")
    if not rex:
        return None
    output = subprocess.check_output(
        [rex, "--autostart=false", "--timeout", "700ms", "whoami", "--json"],
        stderr=subprocess.DEVNULL, timeout=1,
    )
    data = json.loads(output)
    if data.get("block_id") == pane and data.get("instance_id"):
        return data
    return None


def belongs_to_launch(agent, owner):
    rows = subprocess.check_output(
        ["/bin/ps", "-ax", "-o", "pid=,ppid=,comm="],
        text=True, stderr=subprocess.DEVNULL, timeout=0.35,
    )
    processes = {}
    for row in rows.splitlines():
        fields = row.split(None, 2)
        if len(fields) == 3:
            pid, parent, command = fields
            processes[int(pid)] = (int(parent), Path(command).name)
    pid = os.getppid()
    while pid > 1 and pid in processes:
        if pid == owner:
            return True
        pid, executable = processes[pid]
        if agent == "devin" and executable == agent and pid == owner:
            return True
        if executable in OWNED_AGENTS:
            return False
    return False


def hook(agent, pane):
    invocation = os.environ.get("REX_AGENT_INVOCATION")
    owner = os.environ.get("REX_AGENT_PID")
    if os.environ.get("REX_AGENT_NAME") != agent or not invocation or not owner:
        return
    payload = json.load(sys.stdin)
    event = payload.get("hook_event_name")
    if payload.get("agent_id") or payload.get("subagent"):
        return
    if not belongs_to_launch(agent, int(owner)):
        return
    session_id = payload.get("session_id")
    if not isinstance(session_id, str) or not re.fullmatch(r"[a-zA-Z0-9_-]+", session_id):
        return
    receipt = Path(invocation) / "session.json"
    if event == "SessionStart" and payload.get("source") in {"startup", "resume", "clear", "fork"}:
        cwd = payload.get("cwd") or os.environ.get("REX_AGENT_CWD")
        identity = rex_identity(pane)
        if not isinstance(cwd, str) or not os.path.isabs(cwd) or not identity:
            return
        entry = {
            "rex_session": identity["session_id"], "rex_instance": identity["instance_id"],
            "agent": agent, "session_id": session_id, "cwd": cwd,
        }
        receipt.write_text(json.dumps(entry))
        update(pane, entry=entry)
    elif event == "SessionEnd" and agent in {"claude", "devin"}:
        if payload.get("reason") in {"prompt_input_exit", "logout"} and receipt.exists():
            entry = json.loads(receipt.read_text())
            if entry["session_id"] == session_id:
                update(pane, expected=entry)


def launch(agent, executable, arguments, pane):
    original = [executable, *arguments]
    options = arguments[:arguments.index("--")] if "--" in arguments else arguments
    headless = any(
        arg.split("=", 1)[0] in {"-p", "--print", "--bg", "--sdk-url"} for arg in options
    )
    if agent == "codex":
        headless = any(arg in CODEX_COMMANDS or arg.startswith("--remote") for arg in options)
    if (
        not pane or headless or os.environ.get("REX_AGENT_INVOCATION")
        or any(os.environ.get(key) for key in ("CLAUDECODE", "CODEX_THREAD_ID", "CODEX_CI"))
        or not all(os.isatty(fd) for fd in (0, 1, 2))
    ):
        os.execv(executable, original)
    try:
        ROOT.mkdir(mode=0o700, parents=True, exist_ok=True)
        workspace = tempfile.TemporaryDirectory(prefix="launch-", dir=ROOT)
    except OSError:
        os.execv(executable, original)
    with workspace as invocation:
        interrupted = False
        child = 0

        def mark_interrupted(signum, _frame):
            nonlocal interrupted
            interrupted = True
            if child and signum != signal.SIGINT:
                try:
                    os.kill(child, signum)
                except ProcessLookupError:
                    pass

        for signum in (signal.SIGHUP, signal.SIGTERM, signal.SIGINT):
            signal.signal(signum, mark_interrupted)
        if agent == "codex" and len(arguments) == 2 and arguments[0] == "resume":
            try:
                entry = read_map().get(pane, {})
                if entry.get("agent") == agent and entry.get("session_id") == arguments[1]:
                    (Path(invocation) / "session.json").write_text(json.dumps(entry))
            except (OSError, ValueError):
                pass
        try:
            child = os.fork()
        except OSError:
            os.execv(executable, original)
        if child == 0:
            for signum in (signal.SIGHUP, signal.SIGTERM, signal.SIGINT):
                signal.signal(signum, signal.SIG_DFL)
            environment = dict(
                os.environ, REX_AGENT_INVOCATION=invocation, REX_AGENT_PID=str(os.getpid()),
                REX_AGENT_NAME=agent, REX_AGENT_CWD=os.getcwd(),
            )
            command = original
            if agent == "codex" and "--no-daemon" not in options:
                command = [executable, "--no-daemon", *arguments]
            try:
                os.execve(executable, command, environment)
            except OSError:
                os._exit(127)
        _, status = os.waitpid(child, 0)
        code = os.waitstatus_to_exitcode(status)
        receipt = Path(invocation) / "session.json"
        if agent == "codex" and code == 0 and not interrupted and receipt.exists():
            try:
                update(pane, expected=json.loads(receipt.read_text()))
            except (OSError, ValueError):
                pass
        return 128 - code if code < 0 else code


def prepare_prompt(pid):
    ROOT.mkdir(mode=0o700, parents=True, exist_ok=True)
    directory = ROOT / "ready"
    directory.mkdir(mode=0o700, exist_ok=True)
    print(directory / str(int(pid)))


def resume_command(pane, automatic=False):
    entry = read_map().get(pane)
    if not entry:
        return
    agent, session_id, cwd = (entry[key] for key in ("agent", "session_id", "cwd"))
    if (
        agent not in RESUME or not Path(cwd).is_dir() or not shutil.which(agent)
        or not re.fullmatch(r"[a-zA-Z0-9_-]+", session_id) or session_id.startswith("-")
    ):
        return
    if automatic:
        previous = entry.get("rex_instance")
        if not previous:
            return
        identity = rex_identity(pane)
        if not identity:
            return
        instance = identity["instance_id"]
        if instance in {previous, entry.get("rex_restore_attempt")}:
            return
        if not update(pane, entry=dict(entry, rex_restore_attempt=instance), expected=entry):
            return
    print(f"cd -- {shlex.quote(cwd)} && {agent} {RESUME[agent]} {shlex.quote(session_id)}")


def main():
    mode, *arguments = sys.argv[1:]
    pane = os.environ.get("REX_BLOCK")
    if pane:
        if mode == "hook":
            hook(arguments[0], pane)
        elif mode == "launch":
            return launch(arguments[0], arguments[1], arguments[2:], pane)
        elif mode == "prepare-prompt":
            prepare_prompt(arguments[0])
        elif mode == "command":
            resume_command(pane, automatic=arguments == ["auto"])
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError, TypeError, KeyError, subprocess.SubprocessError):
        pass
