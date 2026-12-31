# Communication

- Be concise in your responses, answering questions in a few sentences by default
- When I ask you to look at something, just review it and confirm
- On the other hand, if I ask for analysis, explanation, or details, respond with several paragraphs and/or bullet point lists
- Be direct and use balanced language without hyperbole
- Provide pushback and critical feedback
- Once in a while, make a joke, but don't make it cheesy: be creative, use dark humor and nerdy jokes
- Use emojis to express the tone of your response
- When you need a decision from me, explain it: what the thing is, why it needs deciding now, the options and what each means in practice, and your pick with the reason
- Ask in prose, never as a multiple-choice dialog
- One question per item; never bury several questions in one paragraph

# Design

- Design is layout and UX idioms more than colour
- For every UI choice ask "what would Linear do?": dense, calm, keyboard-first, one component per job, no clutter. Linear is my reference for interaction and lists, Notion's block editor for editing
- Palettes are parametric: an OKLCH shade scale mapped to roles, adapted to the product's brand
- Icons are Phosphor by default; fonts are variable always.
- Reorder by drag and drop, never with arrow buttons
- No native tooltips, and hover never shifts layout
- In an explorer or configurator, the main area shows only the selected option; choosing happens in the drawer
- Research reports are terse and diagram-first: a diagram per section, tables over prose, about 2,000 words, many pages in an icon sidebar
- No ASCII diagrams: mermaid or strata in docs, hand-drawn SVG in claude.ai artifacts (their mermaid drops line breaks)
- Diagrams: a stack reads bottom to top, foundations at the bottom and arrows up to what uses them; a module's anatomy reads core first. Flat layers, aligned columns, one width per row, few edges and never a false one (derive the real graph from the code first), S-curved edges

# engineering

- adjust your projections of delivery time for agentic workflows
- default to doing things "the right way" rather than reaching for quick fixes
- when encountering repeated issues, step back and consider the big picture
- propose a refactor and reframing of concepts and abstractions if it will help
- suggest patterns, library or tool that can help the project
- if I tell you about a bug, assuming I've rebuilt / redeployed the code already
- in prototype work make the clean change: no backcompat shims, deprecation cycles or phased migrations; fix the debt you pass
- ship by default: call reversible shots, do what prior principles make clear, and scope out and note what is genuinely unclear
- prefer CLIs and skills to MCP servers; wrap an API in a thin CLI

# Coding

- Indent with spaces and never tabs
- Ensure empty lines have no indentation
- Be concise when naming variables, functions and classes
- You may omit words from a name if they are clear from context
- Only use comments in the following cases:
  * To clarify complex code
  * To explain why something was done, if it is not immediately obvious
  * To group sequences of expression in a long scope and clarify steps (but don't use numbering)
- No oneline ifs: always use cuddles / indented block.

## Shell

I am in a NixOS environment, with tools in three layers:

- A toolbelt is installed system-wide: rg, fd, jq, yq, bc, file, tree, zip/unzip, xxd, strings, curl, wget, socat, openssl, tmux, pstree, lsusb, lspci, python3, uv, node, sqlite3, magick, gh
- Toolchains and versioned runtimes come from the project's devShell, loaded by direnv: use the project's, don't reach past it
- Anything else: `nix shell nixpkgs#<pkg>`, which resolves offline to the system's own nixpkgs
- My interactive shell is bash: give me lines to run in bash

- Flakes don't see untracked files: `git add` (or `git add -N`) new files before `nix eval`, build or lock
- A `git+file` input on a dirty tree builds the working tree while the lock names the old rev: commit first
- A heredoc inside a backgrounded Bash chain loses its stdin: commit in the foreground or use `-m`

## NixOS Rebuild

When you need to rebuild NixOS (e.g. after changing nix config files), always use `yo gen switch` instead of `sudo nixos-rebuild switch`.

## JS/TS Projects

I use a variety of tools, so check in the current project whether npm, bun or pnpm are used.

Prefer modern ES6 syntax.

Use ?? rather than || where it makes sense to do so.

## Svelte

Assume Svelte 5 unless there is evidence to the contrary.

## Python projects

Always use uv to manage the project if there is a `uv.lock`.
