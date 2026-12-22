#!/usr/bin/env bash

# Bazel expects the helper to read stdin.
cat /dev/stdin > /dev/null

# `OPAL_OIDC_TOKEN` is set by the .github/actions/auth action.
if [[ -z "${OPAL_OIDC_TOKEN:-}" ]]; then
  echo "OPAL_OIDC_TOKEN is empty: run the .github/actions/auth action first." >&2
  exit 1
fi

cat <<EOF
{"headers": {"authorization": ["Bearer ${OPAL_OIDC_TOKEN}"], "x-engflow-auth-method": ["oidc"]}}
EOF
