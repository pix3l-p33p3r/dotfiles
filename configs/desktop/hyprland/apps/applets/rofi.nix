{ pkgs, lib, ... }:
{
  programs.rofi = {
    enable = true;

    # Home Manager folded extraConfig into settings. Stylix also sets
    # settings.font from the popup size, so the explicit size has to win.
    settings = {
      font = lib.mkForce "JetBrainsMono Nerd Font 18";

      modi = "run,window,combi";

      show-icons = true;
      icon-theme = "Papirus-Dark";
      display-drun = "Applications";
      display-run = "Run";
      display-window = "Windows";
      display-ssh = "SSH";
      display-combi = "All";

      width = 600;
      lines = 5;
      columns = 2;

      combi-hide-mode-prefix = true;
      disable-history = false;
      sort = true;
      sorting-method = "fzf";
      case-sensitive = false;
      cycle = true;

      sidebar-mode = true;
      eh = 1;
      auto-select = false;
      parse-hosts = true;
      parse-known-hosts = true;
      hide-scrollbar = true;
      location = 0;

      terminal = "${pkgs.kitty}/bin/kitty";

      prompt = "Search";

      click-to-exit = true;

      drun-display-format = "{icon} {name}";
      window-format = "{w} {c} {t}";
    };

    plugins = with pkgs; [
      rofi-calc
      rofi-emoji
      rofi-power-menu
    ];
  };
}
