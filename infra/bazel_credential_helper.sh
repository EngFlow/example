#!/usr/bin/env bash

# Bazel expects the helper to read stdin.
cat /dev/stdin > /dev/null

# `OPAL_OIDC_TOKEN` is set by the .github/actions/auth action.
cat <<EOF
{"headers": {"authorization": ["Bearer ${OPAL_OIDC_TOKEN}"], "x-engflow-auth-method": ["oidc"]}}
EOF
