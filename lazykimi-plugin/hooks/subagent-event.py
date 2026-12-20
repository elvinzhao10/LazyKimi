"""Read one bounded Kimi child hook and record only project-level metadata."""

import datetime
import json
import os
import re
import stat
import sys


def identifier(value):
    return (isinstance(value, str) and re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._:@/+-]{0,159}", value)
            and not re.fullmatch(r"sk-[A-Za-z0-9_-]{20,}", value))


def observe(payload, role, event):
    session = payload.get("session_id")
    cwd = payload.get("cwd")
    if (payload.get("hook_event_name") != event or not identifier(session)
            or not isinstance(cwd, str) or not os.path.isabs(cwd)):
        return
    agent = payload.get("agent_id")
    if agent is not None and not identifier(agent):
        return
    record = {
        "event": event, "session_id": session, "agent_id": agent, "agent_type": role,
        "completion_authority": False,
        "occurred_at": datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="milliseconds").replace("+00:00", "Z"),
    }
    if agent is None:
        record["identity_scope"] = "role"
    line = (json.dumps(record) + "\n").encode()
    directory = os.open(os.path.join(cwd, ".lazykimi"), os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
    try:
        flags = os.O_APPEND | os.O_CREAT | os.O_WRONLY | os.O_NOFOLLOW | os.O_NONBLOCK
        fd = os.open("native-subagent-events.jsonl", flags, 0o600, dir_fd=directory)
        try:
            info = os.fstat(fd)
            if stat.S_ISREG(info.st_mode) and info.st_nlink == 1:
                os.write(fd, line)
        finally:
            os.close(fd)
    finally:
        os.close(directory)


def main():
    try:
        payload = json.load(sys.stdin)
    except (ValueError, RecursionError):
        return
    if not isinstance(payload, dict):
        return
    role = payload.get("agent_type") or payload.get("agent_type_name") or payload.get("agent_name")
    if not isinstance(role, str):
        return
    print(role)
    if identifier(role):
        try:
            observe(payload, role, sys.argv[1])
        except (OSError, ValueError, AttributeError, NotImplementedError):
            # Advisory metadata must never prevent the existing evidence gate.
            return


if __name__ == "__main__":
    main()
