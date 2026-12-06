---
status: accepted
title: Services reach a command through yo with
---

Supersedes [secretEnv exports secrets to shells](corpus:decision/26-03-29-secretenv-exports-secrets-to-shells)
and [agents get service tokens through secretEnv](corpus:decision/26-09-23-agents-get-tokens-through-secretenv).
Modelled on q-tool's `q with <service> -- <cmd>` at work.

## Context

`secretEnv` exported the Hetzner, Gandi, Cloudflare and Telegram tokens
into every shell. Every agent session and everything it ran (an install
script, a dependency's postinstall) held them, though few commands ever
needed one. The Hetzner token alone can delete the servers and the
Storage Box with every backup. A rotation also left each running session
holding the dead value until restarted, which bit on 5 Dec 2026.

## Decision

A module declares a service, the variables it sets and the sops secret
each reads: `yo.services.hetzner.HCLOUD_TOKEN = "hetzner-api-key"`.
`lib/secret.nix` declares the secrets and writes `/etc/yo/services.json`,
names and paths only. `yo with <service> -- <cmd>` reads the files and
runs the one command with them in its environment; nothing else gets
them, and each run reads the current value.

Agents are fenced as q fences its store: Claude Code denies reading
`/run/secrets` (`Read(//run/secrets/**)`, which also closes it to the
sandbox), and excludes `yo with` from the sandbox, so a service's keys
reach a command through `yo with` alone. The settings merge unions these
lists with the ones `q setup` writes, so neither erases the other.

## Consequences

- No shell or agent session holds a token ambiently; a rotation reaches
  the next `yo with` with no restart.
- An agent can still use a service, visibly: every use is a `yo with`
  command in its transcript and passes the permission check.
- Not a hard boundary. Agents run as `ixxie`, who owns the files, so an
  agent outside the sandbox can read them, and `yo with svc -- sh -c 'echo
  $VAR'` prints one. The fence stops ambient and accidental exposure, not
  a determined agent; that needs a separate user or a human in the loop.
- Variables keep one name per service: both Gandi accounts set
  `GANDI_TOKEN`, chosen by `gandi` or `gandi-cella`.
