"""Detect running agent processes (Claude Code / Codex) in tmux windows."""

import subprocess
from collections import deque
from pathlib import Path
from typing import Optional


def get_running_agents() -> dict[str, Optional[tuple[str, str]]]:
    """Detect running agent processes for all agent tmux windows.

    Returns {"agent-name": ("claude", "active") | ("codex", "idle") | None}
    Tuple of (tool, status) where status is "active" | "idle" | "waiting".
    """
    pane_pids = _get_tmux_pane_pids()
    if not pane_pids:
        return {}

    children_map, comm_map = _build_process_tree()
    return {
        name: _detect_agent_process(pids, children_map, comm_map)
        for name, pids in pane_pids.items()
    }


def read_agent_status(worktree_path: Path) -> Optional[str]:
    """Read .agents-status file from a worktree. Returns status string or None."""
    status_file = worktree_path / ".agents-status"
    try:
        content = status_file.read_text().strip()
        if "\t" in content:
            return content.split("\t", 1)[0]
        return content or None
    except (OSError, ValueError):
        return None


def get_agent_pane_ids() -> dict[str, str]:
    """Return agent name → tmux pane ID (e.g. '%3') for all '[agent] <name>' windows."""
    result = subprocess.run(
        ["tmux", "list-panes", "-a", "-F", "#{window_name}\t#{pane_id}"],
        capture_output=True, text=True,
    )
    if result.returncode != 0:
        return {}

    panes: dict[str, str] = {}
    for line in result.stdout.splitlines():
        parts = line.split("\t", 1)
        if len(parts) != 2:
            continue
        window_name, pane_id = parts
        if not window_name.startswith("[agent] "):
            continue
        name = window_name.removeprefix("[agent] ")
        panes[name] = pane_id
    return panes


def _get_tmux_pane_pids() -> dict[str, list[int]]:
    """Parse tmux pane PIDs for '[agent] <name>' windows."""
    result = subprocess.run(
        ["tmux", "list-panes", "-a", "-F", "#{window_name}\t#{pane_pid}"],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        return {}

    pids: dict[str, list[int]] = {}
    for line in result.stdout.splitlines():
        parts = line.split("\t", 1)
        if len(parts) != 2:
            continue
        window_name, pid_str = parts
        if not window_name.startswith("[agent] "):
            continue
        name = window_name.removeprefix("[agent] ")
        try:
            pids.setdefault(name, []).append(int(pid_str))
        except ValueError:
            continue
    return pids


def _build_process_tree() -> tuple[dict[int, list[int]], dict[int, str]]:
    """Build children map and command map from ps output."""
    result = subprocess.run(
        ["ps", "-eo", "pid,ppid,comm"],
        capture_output=True,
        text=True,
    )
    children: dict[int, list[int]] = {}
    comms: dict[int, str] = {}

    for line in result.stdout.splitlines()[1:]:  # skip header
        fields = line.split()
        if len(fields) < 3:
            continue
        try:
            pid, ppid = int(fields[0]), int(fields[1])
        except ValueError:
            continue
        comm = fields[2]
        comms[pid] = comm
        children.setdefault(ppid, []).append(pid)

    return children, comms


def _detect_agent_process(
    pane_pids: list[int],
    children_map: dict[int, list[int]],
    comm_map: dict[int, str],
) -> Optional[tuple[str, str]]:
    """BFS from pane PIDs through process tree, match claude or codex.

    Returns (tool, "active") — status is refined later with .agents-status file.
    """
    queue: deque[tuple[int, int]] = deque((pid, 0) for pid in pane_pids)
    visited: set[int] = set(pane_pids)

    while queue:
        pid, depth = queue.popleft()

        comm = comm_map.get(pid, "")
        basename = comm.rsplit("/", 1)[-1].lower()
        if "claude" in basename:
            return ("claude", "active")
        if "codex" in basename:
            return ("codex", "active")

        if depth < 4:
            for child in children_map.get(pid, []):
                if child not in visited:
                    visited.add(child)
                    queue.append((child, depth + 1))

    return None
