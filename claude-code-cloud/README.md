# EngFlow in Claude Code cloud sessions

**Experimental.** These files let Bazel in a [Claude Code cloud session](https://code.claude.com/docs/en/claude-code-on-the-web) use an EngFlow cluster. The cluster downloads external dependencies with the Remote Asset API, and gives the session a remote cache, remote execution, build results, and MCP tools.

In a cloud session, GitHub archive downloads get `403 Forbidden`, so Bazel cannot fetch most dependencies. With these files, the cluster downloads them.

For the full setup, see [Use EngFlow in Claude Code cloud sessions](https://docs.engflow.com/re/client/claude-code-cloud.howto.html).

## Install

Run this at the root of your Bazel repo:

```bash
ENGFLOW_CLUSTER=<cluster host> \
  bash <(curl --fail --silent --location https://raw.githubusercontent.com/EngFlow/example/main/claude-code-cloud/install.sh)
```

For remote execution, also set `ENGFLOW_RE_IMAGE=docker://<image>` and `ENGFLOW_RE_POOL=<pool>`. The image must match the CPU type of the pool (amd64 or arm64). Without an image, actions run in the cloud VM.

Then commit the files:

```bash
git add .engflow/cloud-bridge .claude/settings.json
git add --force .mcp.json
git commit --message "Add the EngFlow Cloud Bridge"
```

## Files

| File | Installed as | Purpose |
|:-----|:-------------|:--------|
| `install.sh` | Not installed | Copies `template/` into the repo and replaces the placeholders. |
| `template/README.md` | `.engflow/cloud-bridge/README.md` | Explains each file and flag. Give it to your coding agent. |
| `template/bazelrc` | `.engflow/cloud-bridge/bazelrc` | The Bazel flags, in the `engflow_cloud` config. |
| `template/session_start.sh` | `.engflow/cloud-bridge/session_start.sh` | The SessionStart hook. It runs only in cloud sessions. |
| `template/forwarder.py` | `.engflow/cloud-bridge/forwarder.py` | Optional. Keeps TLS end to end between Bazel and the cluster. |

`install.sh` also adds the hook and an MCP approval to `.claude/settings.json`, and an `engflow` server to `.mcp.json`.
