{
  description = "pixel-peeper flake on T";
  
  inputs = {
    # Pinned to the current nixos-unstable channel commit (Hydra-built/cached)
    # for reproducible fast rebuilds and to avoid source builds for insecure-flagged
    # packages like old librewolf. To bump: run
    #   curl -sL https://channels.nixos.org/nixos-unstable/git-revision
    # then update the rev here and `nix flake lock --update-input nixpkgs`.
    # Pinned to the current nixos-unstable channel commit (Hydra-built/cached).
    # Bump: curl -sL https://channels.nixos.org/nixos-unstable/git-revision
    nixpkgs.url = "github:NixOS/nixpkgs/c555305170f8bdcc9d420912c04cdf3d6d61d08c";
    catppuccin = {
      url = "github:catppuccin/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      # Don't follow our nixpkgs - let lanzaboote use its own tested version
      # inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    stylix = {
      url = "github:danth/stylix/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      # Don't follow our nixpkgs — sops-nix's Go vendor hash is computed
      # against its own tested nixpkgs; overriding causes hash mismatches.
      # inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-catppuccin-plymouth = {
      url = "github:GGetsov/nixos-catppuccin-plymouth";
      flake = false;
    };
    nur = {
      # Nix User Repository — used for `pkgs.nur.repos.rycee.firefox-addons.*`
      # in configs/browsers/librewolf.nix and configs/browsers/firefox.nix.
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware = {
      # T14s Gen 2i has no model-specific profile — import
      # lenovo-thinkpad-t14s and keep i915/PSR local. Their nixpkgs is
      # only for upstream tests; modules do not evaluate it.
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    winapps = {
      url = "github:winapps-org/winapps";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Google Antigravity suite (hub/agent app, IDE, CLI `agy`, Python SDK).
    # Keep its own nixpkgs — packages are mostly prebuilt binaries + FHS wrap.
    antigravity = {
      url = "github:Hy4ri/antigravity-flake";
    };
    # Unofficial ChatGPT / Codex desktop for Linux — wraps OpenAI's official
    # Linux .deb. Keep its own nixpkgs so the project cachix hits.
    codex-desktop-linux = {
      url = "github:ilysenko/codex-desktop-linux";
    };
    # Prebuilt nix-index database for `comma` (`, pkg`).
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Host-GPU wrapper for Nix GUI apps on Ubuntu. Follow our nixpkgs so
    # libGLX and Chrome share one glibc.
    nixgl = {
      url = "github:nix-community/nixGL";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Mesa 25.0 for Chrome on the AMD dGPU (see homes/elel-yak/modules/desktop.nix).
    # Mesa 26.3 radeonsi/RADV reject this host's 5.15 kernel (amdgpu DRM 3.42).
    nixpkgs-mesa-amd.url = "github:NixOS/nixpkgs/nixos-25.05";
  };
  
  outputs = { self, nixpkgs, catppuccin, lanzaboote, home-manager, stylix, zen-browser, sops-nix, nixos-catppuccin-plymouth, nur, winapps, nixos-hardware, antigravity, codex-desktop-linux, nix-index-database, nixgl, ... }@inputs: let
    system = "x86_64-linux";
    aarch64 = "aarch64-linux";
    # Shared overlay list for NixOS and Home Manager. Keep empty unless a
    # local override is still ahead of the pinned nixos-unstable channel.
    overlays = [ ];
    nixpkgsConfig = {
      allowUnfree = true;
      # No more permittedInsecurePackages for librewolf: we now use an official
      # prebuilt AppImage (not the nixpkgs source derivation that was flagged insecure).
    };
    pkgs = import nixpkgs {
      inherit system;
      config = nixpkgsConfig;
      overlays = overlays;
    };
  in {
    # ===== NixOS Configuration =====
    nixosConfigurations.alucard = nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = { inherit inputs self; };
      modules = [
        { nixpkgs.overlays = overlays; }
        { nixpkgs.config = nixpkgsConfig; }

        ./machines/alucard
        sops-nix.nixosModules.sops
        lanzaboote.nixosModules.lanzaboote
        catppuccin.nixosModules.catppuccin
      ];
    };

    # ===== Pixel Terminal AVF guest (aarch64) =====
    nixosConfigurations.pixel-terminal = nixpkgs.lib.nixosSystem {
      system = aarch64;
      specialArgs = { inherit inputs self; };
      modules = [
        { nixpkgs.overlays = overlays; }
        { nixpkgs.config = nixpkgsConfig; }
        ./machines/pixel-terminal
      ];
    };
    
    # ===== Standalone Home Manager Configuration =====
    homeConfigurations."pixel-peeper@alucard" = home-manager.lib.homeManagerConfiguration {
      inherit pkgs;
      extraSpecialArgs = { inherit inputs self; wallpaper = self + "/assets/wallpapers/alucard.jpg"; };
      modules = [
        ./homes/pixel-peeper
        catppuccin.homeModules.catppuccin
        inputs.zen-browser.homeModules.twilight
        inputs.codex-desktop-linux.homeManagerModules.default
        sops-nix.homeManagerModules.sops
      ];
    };

    # ===== 1337 Cluster Deviant Home Manager (Ubuntu + nix-user-chroot) =====
    homeConfigurations."elel-yak" = home-manager.lib.homeManagerConfiguration {
      inherit pkgs;
      extraSpecialArgs = {
        inherit inputs self antigravity codex-desktop-linux;
        nixGLIntel = (import nixgl {
          inherit pkgs;
          enable32bits = false;
        }).nixGLIntel;
      };
      modules = [
        ./homes/elel-yak/home.nix
        catppuccin.homeModules.catppuccin
        nix-index-database.homeModules.nix-index
        { programs.nix-index-database.comma.enable = true; }
      ];
    };

    # Standalone HM for Pixel guest (also wired via NixOS HM module).
    homeConfigurations.droid = home-manager.lib.homeManagerConfiguration {
      pkgs = import nixpkgs {
        system = aarch64;
        config = nixpkgsConfig;
        overlays = overlays;
      };
      extraSpecialArgs = { inherit inputs self; };
      modules = [ ./homes/droid ];
    };

    # Project tools share the desktop's nixpkgs pin and load on demand.
    devShells.${system} = {
      rust = pkgs.mkShell { packages = with pkgs; [ rustc cargo rustfmt clippy rust-analyzer pkg-config ]; };
      go = pkgs.mkShell { packages = with pkgs; [ go gopls ]; };
      zig = pkgs.mkShellNoCC { packages = with pkgs; [ zig zls ]; };
      clang = pkgs.mkShell.override { stdenv = pkgs.llvmPackages.stdenv; } {
        packages = [ pkgs.clang-tools ];
      };
    };

    # Convenience: nix run .#hm -- switch --flake .#elel-yak
    packages.${system}.hm = home-manager.packages.${system}.default;

    # On-demand hardware scan. Do not commit the JSON (gitignore).
    #   sudo nix run .#facter -- -o /tmp/facter.json
    apps.${system}.facter = {
      type = "app";
      program = "${pkgs.nixos-facter}/bin/nixos-facter";
    };
  };
}

