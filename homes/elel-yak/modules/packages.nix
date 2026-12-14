{ pkgs, ... }:
let
  kubernetesTuis = pkgs.callPackage ../../../configs/devops/kubernetes-tuis.nix { };
  grokVersion = "2.0.15";
  agentHost = pkgs.fetchurl {
    url = "https://x.ai/cli/unified/agent-host-${grokVersion}-linux-x86_64";
    executable = true;
    # fetchurl hashes executable files as NARs. Upstream's .sha256 for the raw file is
    # 20ffe0ce67642d8e24092ec0e63d7ae0c3108c8aaf804f929066a63f583cf7cf.
    hash = "sha256-GT0akNKwfNayVbLcG82tS0D68lqKFllJsvivHp8LcZ8=";
  };
  grok = pkgs.writeShellScript "grok-agent" ''
    export GROK_DISABLE_AUTOUPDATER=1
    exec ${agentHost} "$@"
  '';
  grokAgent = pkgs.linkFarm "grok-agent-${grokVersion}" (map (name: {
    name = "bin/${name}";
    path = grok;
  }) [ "agent-host" "agent" "cursor-agent" "grok" ]);
in
{
  home.packages = with pkgs; [
    # ── Shell / navigation ─────────────────────────────────────────────
    zsh
    atuin
    carapace
    nushell
    zoxide
    direnv
    starship # optional; agkozak stays default via zap

    # ── Files ──────────────────────────────────────────────────────────
    bat
    eza
    fd
    fzf
    tree
    trashy
    # yazi: programs.yazi in configs/terminal/yazi.nix
    sl
    dust
    duf
    procs
    jq
    yq-go
    fq

    # ── Sysinfo / TUI ──────────────────────────────────────────────────
    btop
    bottom
    macchina
    fastfetch
    nix-tree

    # ── Text ───────────────────────────────────────────────────────────
    glow
    ripgrep
    tldr
    neovim
    helix
    delta

    # ── Net ────────────────────────────────────────────────────────────
    gping
    curl
    wget

    grokAgent

    # ── Terminal ───────────────────────────────────────────────────────
    tmux

    # ── VCS + lazy TUIs ────────────────────────────────────────────────
    git
    git-lfs
    git-crypt
    git-secrets
    gh
    glab
    gitui
    tig
    git-interactive-rebase-tool
    lazygit
    ku
    k9s
    kubernetesTuis.sofka
    kubernetesTuis.lazykube
    lazydocker
    lazyjournal
    lazysql
    jujutsu

    # ── Lint / fmt ─────────────────────────────────────────────────────
    shellcheck
    shfmt
    # hadolint: broken on current nixos-unstable (spdx vs Cabal-syntax). Re-add when fixed.
    yamllint
    prettier

    # ── Build / langs ──────────────────────────────────────────────────
    cmake
    ninja
    meson
    pkg-config
    # Node binary only. npm, npx, yarn, and pnpm stay out of the global
    # profile — a JS repo gets them from its own devenv, then toolchain-gc.
    nodejs-slim
    (python3.withPackages (ps: [
      ps.openai
      ps.textual # 42_Holes TUI; profile python has no pip
    ]))
    (pipx.overrideAttrs (_: {
      doCheck = false;
      doInstallCheck = false;
    }))

    # ── nvim LSP / fmt essentials ──────────────────────────────────────
    tree-sitter
    nixd
    pyright
    ruff
    bash-language-server
    typescript-language-server
    lua-language-server
    yaml-language-server
    nixfmt
    stylua
    black

    # ── Fonts (Electron FHS blanks text without these — /usr is shadowed) ─
    cantarell-fonts
    dejavu_fonts
    noto-fonts
    gsettings-desktop-schemas

    # ── Media (ImageMagick `animate` shells out to this) ──────────────
    ffmpeg-headless

    # ── Browser (dock) ─────────────────────────────────────────────────
    google-chrome

    # ── GUI apps (Nix-managed; launchers nix-enter + nixGLIntel) ──────
    kitty
    (pkgs.callPackage ../../../configs/editors/code-cursor.nix { })
    (pkgs.callPackage ../../../configs/editors/grok-bot.nix { })

    # ── Nix tooling (needed for HM activation / nix-env) ────────────
    nix
    # Project environments remain available through devenv.
    devenv
    # Nix authoring, linting, inspection, caching, pinning, and agent MCP.
    statix
    deadnix
    nix-output-monitor
    nvd
    cachix
    nix-inspect
    tack
    mcp-nixos
    # Thin elan launcher only — toolchains live under $ELAN_HOME on goinfre.
    elan
  ];
}
