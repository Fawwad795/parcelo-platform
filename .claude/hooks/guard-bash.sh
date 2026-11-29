#!/usr/bin/env bash
# PreToolUse guard for Claude Code's Bash tool.
#
# Claude Code sends the pending tool call as JSON on stdin. This script reads
# the shell command from .tool_input.command and refuses commands that change
# cloud resources, destroy work, skip safety checks or read secrets.
#
#   exit 0  no objection; Claude Code's normal permission rules then apply
#   exit 2  blocked; the message on stderr is shown to Claude as the reason
#
# It only applies to commands Claude runs. Commands you type in your own
# terminal are not affected. Test it with: make harness-test
#
# This is a speed bump, not a sandbox. A determined agent could still find a
# way round a pattern list. The real protections are the ones in the cloud:
# least-privilege roles, the approval gate on the workflows and the Free plan.

set -uo pipefail

block() {
  printf 'Blocked by .claude/hooks/guard-bash.sh: %s\n' "$1" >&2
  printf 'This is a learning project. Tell the user the command and why; the user runs it.\n' >&2
  exit 2
}

if ! command -v jq >/dev/null 2>&1; then
  block "jq is not installed, so the guard cannot read the command (sudo apt-get install jq)"
fi

input="$(cat)"
cmd="$(jq -r '.tool_input.command // empty' <<<"$input" 2>/dev/null)" ||
  block "could not parse the hook input as JSON"
[[ -z "$cmd" ]] && exit 0

# Collapse whitespace so patterns do not depend on spacing or line breaks.
flat="$(tr '\n\t' '  ' <<<"$cmd" | tr -s ' ')"

has() { grep -Eq -- "$1" <<<"$flat"; }

# 1. Infrastructure changes go through the reviewed workflows, never an agent.
if has '(^|[;&|( "'"'"'])(terraform|tofu)( -chdir=[^ ]+)? (apply|destroy|import|force-unlock|taint)([ "'"'"']|$)' ||
  has '(^|[;&|( "'"'"'])(terraform|tofu)( -chdir=[^ ]+)? state (rm|mv|push|replace-provider)([ "'"'"']|$)'; then
  block "Terraform changes are applied by the user or by the terraform workflow after approval"
fi

# 2. AWS: read-only verbs only (describe, list, get, wait, help, sts get-caller-identity).
while read -r svc op; do
  [[ -z "$svc" ]] && continue
  case "$svc $op" in
    "sts get-caller-identity" | "configure list" | "configure get"*) continue ;;
  esac
  [[ "$op" =~ ^(describe|list|get|wait|help) ]] && continue
  [[ "$svc" == "help" || "$svc" == "--version" ]] && continue
  block "aws $svc $op changes or opens something in AWS; only read-only aws commands are allowed"
done < <(grep -Eo '(^|[;&|( "'"'"'])aws( --[a-z-]+( [^ -][^ ]*)?)* [a-z0-9-]+( [a-z0-9-]+)?' <<<"$flat" |
  sed -E 's/^[;&|( "'"'"']//; s/^aws( --[a-z-]+( [^ -][^ ]*)?)* //')

# 3. Destructive cluster and release operations.
if has '(^|[;&|( "'"'"'])kubectl( [^ ]+)* (delete|drain|cordon|replace --force)([ "'"'"']|$)'; then
  block "kubectl delete and drain are for the user to run, for example in a drill"
fi
if has '(^|[;&|( "'"'"'])helm( [^ ]+)* (uninstall|delete)([ "'"'"']|$)'; then
  block "helm uninstall removes a release; the user runs it"
fi

# 4. Git operations that rewrite shared history or skip the secret scan.
if has '(^|[;&|( "'"'"'])git( [^ ]+)* push( [^ ]+)* (--force|--force-with-lease|-f)([ ="'"'"']|$)' ||
  has '(^|[;&|( "'"'"'])git( [^ ]+)* push( [^ ]+)* \+[^ ]+'; then
  block "force-pushing rewrites shared history"
fi
if has '(^|[;&|( "'"'"'])git( [^ ]+)* (commit|push|merge)( [^ ]+)* --no-verify([ "'"'"']|$)'; then
  block "--no-verify skips the pre-commit hooks, including the secret scan"
fi
if has '(^|[;&|( "'"'"'])gh( [^ ]+)* (repo delete|secret set|secret delete|auth token)([ "'"'"']|$)'; then
  block "this gh command deletes a repository or touches credentials"
fi

# 5. Secrets: environment files, Terraform state, cloud and cluster credentials.
# .env.example is a template with no secrets, so remove it before looking for .env.
no_example="${flat//.env.example/}"
if grep -Eq -- '(^|[ /"'"'"'=<])\.env($|[ "'"'"';|&)>]|\.[a-z]+)' <<<"$no_example"; then
  block ".env holds secrets and must not be read or written by an agent"
fi
if has '\.tfstate|\.aws/(credentials|config|login|sso|cli)|\.kube/config|kubeconfig|\.docker/config\.json'; then
  block "state files and credential files must not be read by an agent"
fi

# 6. Piping a download straight into a shell skips every review.
if has '(curl|wget)[^|]*\| *(sudo +)?(ba|z)?sh([ "'"'"']|$)'; then
  block "piping a download into a shell runs unreviewed code; download, read, then run"
fi

# 7. Wiping a home or root directory.
# shellcheck disable=SC2016  # $HOME is meant literally in this pattern
if has '(^|[;&|( "'"'"'])rm( -[a-zA-Z]+)* -[a-zA-Z]*[rR][a-zA-Z]* +(/|~|\$HOME|/home/[^ /]+)/?([ "'"'"']|$)'; then
  block "recursive delete of a root or home directory"
fi

exit 0
