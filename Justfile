
set shell := ["bash", "-uc"]

alias s := switch
alias so := switch-offline
alias e := evtop
alias es := ev-sysmgr
alias f := nixfmt

sys_conf_root := if os() == "macos" { "darwinConfigurations" } else { "nixosConfigurations" }

nix_inputs := "nixpkgs nix-darwin nixos-wsl home-manager system-manager sops-nix mark-shot flyline daeuniverse rust-analyzer-mcp-src qt-rules-mcp-src strata"
my_inputs := "githand my-dotzsh my-dotfiles my-dotvim my-nvimdots my-wezterm sbtpl"

default:
  @just --list

[group('git')]
setup-hook:
  git config core.hooksPath .githooks && chmod +x .githooks/*

# Update the flake inputs about nix and create commit
[group('nix')]
upc-nix:
  nix flake update --commit-lock-file {{nix_inputs}}

# Update the flake inputs starts with 'my-'
[group('nix')]
upc-my:
  nix flake update --commit-lock-file {{my_inputs}}

[group('nix')]
up-my:
  nix flake update {{my_inputs}}

# Update the version/hash pinned in packages/*.nix and create commit
[group('nix')]
upc-pkgs *args:
  ./scripts/update-pkgs.sh {{args}}

# Same as upc-pkgs but leave the changes uncommitted
[group('nix')]
up-pkgs *args:
  ./scripts/update-pkgs.sh --no-commit {{args}}

# Open a nix repl shell with the current profile
[group('nix')]
repl:
  nix repl .

# Open a nix repl shell with the flake
[group('nix')]
repl-flake:
  nix repl -f flake:nixpkgs

# Open a nix repl shell with the nixpkgs
[group('nix')]
repl-pkgs:
  nix repl -f '<nixpkgs>'

# Format nix code using nixfmt
[group('nix')]
nixfmt:
  fd -e nix -X nixfmt

# List the agent skills selected by skills-nix
[group('skills')]
skills-list:
  nix run ./skills-nix#skills-list

# Check the skills-nix child flake (builds the bundle)
[group('skills')]
skills-check:
  #!/usr/bin/env bash
  set -euo pipefail
  nix flake check ./skills-nix --log-format internal-json 2>&1 | rom

# Update the skill inputs in both locks (root and skills-nix)
[group('skills')]
skills-update:
  #!/usr/bin/env bash
  set -euo pipefail
  nix flake update skills-catalog/agent-skills skills-catalog/addyosmani-skills skills-catalog/browser-act-skills skills-catalog/taysi-tsuki skills-catalog/handy-skills
  ( cd skills-nix && nix flake update )
  nix flake check ./skills-nix --log-format internal-json 2>&1 | rom

[group('nix')]
query-all pkgname:
  which {{pkgname}} | xargs realpath | xargs nix why-depends --all /run/current-system

# garbage collect all unused nix store entries(system-wide)
[group('nix')]
gc:
  sudo nix-collect-garbage --delete-older-than 4d

# Evaluate the system toplevel derivation for a host
[group('nix')]
evtop host=`hostname`:
  #!/usr/bin/env bash
  set -uo pipefail
  ev_path="$(just --justfile '{{justfile()}}' sys-top-attr '{{host}}')"
  printf 'nix eval %s\n' "$ev_path"
  nix eval "$ev_path"

[group('nix')]
ev-sysmgr host="debnsm":
  #!/usr/bin/env bash
  set -uo pipefail
  sysmgr_path="$(just --justfile '{{justfile()}}' sysmgr-top-attr '{{host}}')"
  printf 'nix eval %s\n' "$sysmgr_path"
  nix eval "$sysmgr_path"

[group('nix')]
query-depends pkgname host=`hostname`:
  #!/usr/bin/env bash
  set -uo pipefail
  sys_path="$(just --justfile '{{justfile()}}' sys-top-attr '{{host}}')"
  printf 'which %s | xargs realpath | xargs nix-store -q --deriver | xargs nix why-depends --derivation %s\n' "{{pkgname}}" "$sys_path"
  which '{{pkgname}}' | xargs realpath | xargs nix-store -q --deriver | xargs nix why-depends --derivation "$sys_path" 2>/dev/null

[private]
[group('nix')]
sys-top-attr host=`hostname`:
  @printf '%s\n' '.#{{sys_conf_root}}."{{host}}".config.system.build.toplevel'

[private]
[group('nix')]
sysmgr-top-attr host="debnsm":
  @printf '%s\n' '.#systemConfigs."{{host}}".config.build.toplevel'

# Linux
[linux]
[group('nix')]
switch host=`hostname`:
  nh os switch . --hostname {{host}}

[linux]
[group('nix')]
switch-offline:
  nh os switch . --offline

[linux]
[group('nix')]
repl-nh:
  nh os repl .

[linux]
[group('nix')]
query-tree:
  nix-store --gc --print-roots | rg -v '/proc/' | rg -Po '(?<= -> ).*' | xargs -o nix-tree

[linux]
[group('nix')]
query-dep-home pkgname:
  which {{pkgname}} | xargs realpath | xargs nix-store -q --deriver | xargs nix why-depends --derivation .#homeConfigurations.$USER.activationPackage 2>/dev/null

[linux]
[group('nix')]
sysmgr:
  system-manager switch --flake .#debnsm --sudo

# MacOS
[macos]
[group('nix')]
switch:
  nh darwin switch .

[macos]
[group('nix')]
switch-offline:
  nh darwin switch . --offline

[macos]
[group('nix')]
repl-nh:
  nh darwin repl .
