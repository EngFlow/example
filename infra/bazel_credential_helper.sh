#!/usr/bin/env bash

# Bazel expects the helper to read stdin.
cat /dev/stdin > /dev/null

# In CI, `OPAL_OIDC_TOKEN` is a GCP ID token from OIDC federation (see
# .github/actions/opal-oidc-auth).
if [[ -n "${OPAL_OIDC_TOKEN}" ]]; then
  printf '{"headers":{"authorization":["Bearer %s"],"x-engflow-auth-method":["oidc"]}}\n' "${OPAL_OIDC_TOKEN}"
  exit 0
fi

# Otherwise, `OPAL_RPC_CREDENTIALS` is the full credential helper response,
# provided as a secret.
echo "${OPAL_RPC_CREDENTIALS}"
