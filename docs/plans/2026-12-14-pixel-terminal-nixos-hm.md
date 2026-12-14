# Pixel Terminal NixOS + Home Manager CLI

**Status:** implementation-ready  
**Repo:** `dotfiles-terminal` (`pix3l-p33p3r/dotfiles`)  
**Target:** Pixel 10 Pro AVF guest (`droid@nixos`, aarch64, Android 17)

## Settled decisions (user-directed)

| Decision | Rejected | Why |
|---|---|---|
| Fix `nixos-rebuild` warnings first | Ignore warnings | Clean rebuild signal before stacking HM |
| Mirror desktop CLI via HM (zsh/eza/git/gh/… ) | Fresh ad-hoc apt/nix-env | Same mental model as `homes/elel-yak` |
| Include `agy`, grok-build (`agent-host`), `codex`, OpenSSH, Tailscale | Desktop-only IDEs / kitty | Guest is terminal-only; kitty forbidden |
| Ship as flake `nixosConfigurations.pixel-terminal` + `homeConfigurations.droid` | Only patch `/etc/nixos` by hand | Reproducible + PR |

## Scope

1. **AVF warning fixes** in machine module: `system.stateVersion`, postboot `wants=network-online`, override deprecated `mesa.drivers` / `services.resolved.dnssec` where NixOS allows.
2. **System services:** `openssh`, `tailscale` (auth key not committed; activate with `sudo tailscale up`).
3. **HM `droid`:** CLI package set + zsh/atuin/zoxide/direnv; `agy` via antigravity-flake aarch64; `codex` aarch64 musl package; grok `agent-host` aarch64; SSH client config (no sops on phone — generate or copy key).
4. **Multi-arch packaging:** extend `codex-cli.nix` + grok fetch for `aarch64-linux`.
5. **Deploy/verify on device:** shared-folder sync → `nixos-rebuild switch --flake` → `home-manager switch` → smoke (`agy`/`codex`/`nix`/`tailscale`/`ssh`).

## Out of scope

- kitty / Hyprland / desktop Electron IDEs  
- Committing Tailscale auth keys or private SSH keys  
- Replacing the Android-owned guest kernel

## Verification

- `nixos-rebuild dry-build` then `switch` on guest: **zero** evaluation warnings for the four known issues (or documented residual if upstream-only).  
- `home-manager switch --flake .#droid` succeeds.  
- Commands: `nix --version`, `agy --version`, `codex --version`, `grok --version`/`agent-host --help`, `eza --version`, `gh --version`, `tailscale status` (after `up`), `systemctl is-active sshd tailscaled`.
