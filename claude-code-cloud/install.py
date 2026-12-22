#!/usr/bin/env python3
"""Installs the EngFlow Cloud Bridge in a Bazel repo. Run it at the repo root.

It copies template/ to .engflow/cloud-bridge/, adds a SessionStart hook and an
MCP approval to .claude/settings.json, and adds an `engflow` server to
.mcp.json. It does not change .bazelrc or MODULE.bazel.

Usage: ENGFLOW_CLUSTER=<cluster host> \
         [ENGFLOW_RE_IMAGE=docker://...] [ENGFLOW_RE_POOL=<pool>] python3 install.py

If template/ is not next to this script (for example, with
`curl ... | python3 -`), the script downloads it from ENGFLOW_BRIDGE_REF
(default: main) of github.com/EngFlow/example.
"""

import json
import os
import shutil
import stat
import sys
import urllib.request

FILES = ["README.md", "bazelrc", "session_start.sh", "forwarder.py"]
DIR = ".engflow/cloud-bridge"


def main():
    cluster = os.environ.get("ENGFLOW_CLUSTER")
    if not cluster:
        sys.exit("Set ENGFLOW_CLUSTER to the host name of your EngFlow cluster.")
    if not any(os.path.exists(f) for f in ("MODULE.bazel", "WORKSPACE", "WORKSPACE.bazel")):
        sys.exit("Run this at the root of a Bazel repo.")
    image = os.environ.get("ENGFLOW_RE_IMAGE", "")
    pool = os.environ.get("ENGFLOW_RE_POOL", "")

    os.makedirs(DIR, exist_ok=True)
    os.makedirs(".claude", exist_ok=True)
    copy_template()
    os.chmod(f"{DIR}/session_start.sh", os.stat(f"{DIR}/session_start.sh").st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
    fill_placeholders(cluster, image, pool)
    add_hook()
    add_mcp_server(cluster)

    print(f"EngFlow Cloud Bridge installed for {cluster}. Read {DIR}/README.md.")
    print(f"Commit the files: git add --force {DIR} .claude/settings.json .mcp.json")


def copy_template():
    # __file__ is "<stdin>" when the script comes from a pipe.
    template = os.path.join(os.path.dirname(os.path.abspath(__file__)), "template")
    if os.path.isfile(os.path.join(template, "bazelrc")):
        for name in FILES:
            shutil.copyfile(os.path.join(template, name), os.path.join(DIR, name))
        return
    ref = os.environ.get("ENGFLOW_BRIDGE_REF", "main")
    base = f"https://raw.githubusercontent.com/EngFlow/example/{ref}/claude-code-cloud/template"
    for name in FILES:
        with urllib.request.urlopen(f"{base}/{name}") as response, open(os.path.join(DIR, name), "wb") as f:
            shutil.copyfileobj(response, f)


def fill_placeholders(cluster, image, pool):
    for name in os.listdir(DIR):
        path = os.path.join(DIR, name)
        with open(path) as f:
            text = f.read().replace("@CLUSTER@", cluster)
        if name == "bazelrc":
            lines = []
            for line in text.splitlines(keepends=True):
                # Without an image, actions run in the cloud VM.
                if (not image and line.startswith("common:engflow_cloud --config=engflow_cloud_re")) or (
                    not pool and "@RE_POOL@" in line
                ):
                    line = "# " + line
                lines.append(line)
            text = "".join(lines).replace("@RE_IMAGE@", image or "docker://<image>")
            text = text.replace("@RE_POOL@", pool or "<pool>")
        with open(path, "w") as f:
            f.write(text)


def add_hook():
    path = ".claude/settings.json"
    command = '"$CLAUDE_PROJECT_DIR"/.engflow/cloud-bridge/session_start.sh'
    settings = read_json(path)
    groups = settings.setdefault("hooks", {}).setdefault("SessionStart", [])
    if not any(h.get("command") == command for g in groups for h in g.get("hooks", [])):
        groups.append({"hooks": [{"type": "command", "command": command}]})
    approved = settings.setdefault("enabledMcpjsonServers", [])
    if "engflow" not in approved:
        approved.append("engflow")
    write_json(path, settings)


def add_mcp_server(cluster):
    path = ".mcp.json"
    mcp = read_json(path)
    mcp.setdefault("mcpServers", {})["engflow"] = {
        "type": "http",
        "url": f"https://{cluster}/mcp",
        "headers": {"Authorization": "Bearer ${ENGFLOW_JWT:-}"},
    }
    write_json(path, mcp)


def read_json(path):
    if not os.path.exists(path):
        return {}
    with open(path) as f:
        return json.load(f)


def write_json(path, data):
    with open(path, "w") as f:
        json.dump(data, f, indent=2)
        f.write("\n")


if __name__ == "__main__":
    main()
