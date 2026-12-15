#!/usr/bin/env bash
# Installs the EngFlow Cloud Bridge in a Bazel repo. Run it at the repo root.
#
# It copies template/ to .engflow/cloud-bridge/, adds a SessionStart hook and
# an MCP approval to .claude/settings.json, and adds an `engflow` server to
# .mcp.json. It does not change .bazelrc or MODULE.bazel.
#
# Usage: ENGFLOW_CLUSTER=<cluster host> \
#          [ENGFLOW_RE_IMAGE=docker://...] [ENGFLOW_RE_POOL=<pool>] bash install.sh
#
# If template/ is not next to this script (for example, with
# `bash <(curl ...)`), the script downloads it from ENGFLOW_BRIDGE_REF
# (default: main) of github.com/EngFlow/example.
set -euo pipefail

export ENGFLOW_CLUSTER="${ENGFLOW_CLUSTER:?set ENGFLOW_CLUSTER to the host name of your EngFlow cluster}"
[[ -f MODULE.bazel || -f WORKSPACE || -f WORKSPACE.bazel ]] \
  || { echo "Run this at the root of a Bazel repo." >&2; exit 1; }

dir=.engflow/cloud-bridge
files=(README.md bazelrc session_start.sh forwarder.py)
mkdir -p "$dir" .claude

template="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2> /dev/null && pwd)/template"
if [[ -f "$template/bazelrc" ]]; then
  for f in "${files[@]}"; do cp "$template/$f" "$dir/$f"; done
else
  base="https://raw.githubusercontent.com/EngFlow/example/${ENGFLOW_BRIDGE_REF:-main}/claude-code-cloud/template"
  for f in "${files[@]}"; do
    curl --fail --silent --show-error --location --output "$dir/$f" "$base/$f"
  done
fi
chmod +x "$dir/session_start.sh"

python3 -I - << 'EOF'
import json, os

cluster = os.environ["ENGFLOW_CLUSTER"]
image = os.environ.get("ENGFLOW_RE_IMAGE", "")
pool = os.environ.get("ENGFLOW_RE_POOL", "")
d = ".engflow/cloud-bridge"
for name in os.listdir(d):
    path = os.path.join(d, name)
    text = open(path).read().replace("@CLUSTER@", cluster)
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

path = ".claude/settings.json"
command = '"$CLAUDE_PROJECT_DIR"/.engflow/cloud-bridge/session_start.sh'
settings = json.load(open(path)) if os.path.exists(path) else {}
groups = settings.setdefault("hooks", {}).setdefault("SessionStart", [])
if not any(h.get("command") == command for g in groups for h in g.get("hooks", [])):
    groups.append({"hooks": [{"type": "command", "command": command}]})
approved = settings.setdefault("enabledMcpjsonServers", [])
if "engflow" not in approved:
    approved.append("engflow")
with open(path, "w") as f:
    json.dump(settings, f, indent=2)
    f.write("\n")

path = ".mcp.json"
mcp = json.load(open(path)) if os.path.exists(path) else {}
mcp.setdefault("mcpServers", {})["engflow"] = {
    "type": "http",
    "url": f"https://{cluster}/mcp",
    "headers": {"Authorization": "Bearer ${ENGFLOW_JWT:-}"},
}
with open(path, "w") as f:
    json.dump(mcp, f, indent=2)
    f.write("\n")
EOF

cat << EOF
EngFlow Cloud Bridge installed for $ENGFLOW_CLUSTER. Read $dir/README.md.
Commit $dir/, .claude/settings.json, and .mcp.json ('git add --force .mcp.json'
if a gitignore excludes it).
EOF
