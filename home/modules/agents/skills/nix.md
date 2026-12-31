---
name: nix
description: Use when executing bash or shell commands or running CLI tools. Provides guidance for working in a NixOS environment.
user-invocable: false
---

# NixOS Environment

This is a NixOS system. Common CLI tools (rg, fd, jq, yq, bc, python3, node, sqlite3, magick, gh, curl, openssl and more) are installed system-wide; toolchains come from the project's devShell. For anything else, packages are not installed globally.

**NEVER** attempt to install packages. No `apt`, `yum`, `pacman`, `npm install -g`, `pip install`, or similar — they don't exist or won't work here.

Instead, use `nix shell` to temporarily access any tool you need. `nixpkgs` resolves to the system's pinned nixpkgs, offline:

```
nix shell nixpkgs#jq -c 'jq .version package.json'
```

Multiple tools at once:

```
nix shell nixpkgs#curl nixpkgs#jq -c 'curl -s https://api.example.com | jq .'
```

To find the right package name: `nix search --json nixpkgs <query>`
