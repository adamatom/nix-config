# Work laptop: Ubuntu with standalone home-manager and system-manager.
#
# Note: `config` here is the flake-parts config (shared settings, feature
# modules), not the home-manager or system-manager config.
{ config, inputs, ... }:
let
  system = "x86_64-linux";
  nixpkgsSettings = config.shared.nixpkgs;
in
{
  flake.homeConfigurations.adam = inputs.home-manager.lib.homeManagerConfiguration {
    pkgs = import inputs.nixpkgs {
      inherit system;
      inherit (nixpkgsSettings) config overlays;
    };
    modules = [
      config.flake.modules.homeManager.base
      config.flake.modules.homeManager.zsh
      config.flake.modules.homeManager.ai-tools
      config.flake.modules.homeManager.herdr
      config.flake.modules.homeManager.tmux
      config.flake.modules.homeManager.git
      config.flake.modules.homeManager.gdb
      config.flake.modules.homeManager.neovim
      config.flake.modules.homeManager.dev
      config.flake.modules.homeManager.desktop-apps
      config.flake.modules.homeManager.drawio
      config.flake.modules.homeManager.fonts
      config.flake.modules.homeManager.spellchecking
      config.flake.modules.homeManager.firefox
      config.flake.modules.homeManager.ghostty
      config.flake.modules.homeManager.gnome
      config.flake.modules.homeManager.ignore-lid
      config.flake.modules.homeManager.nixgl
      config.flake.modules.homeManager.slack
      config.flake.modules.homeManager.ubuntu
      config.flake.modules.homeManager.mullvad
      config.flake.modules.homeManager.outlook-pwa
      {
        home.packages = [ inputs.system-manager.packages.${system}.default ];
      }
    ];
  };

  flake.systemConfigs.default = inputs.system-manager.lib.makeSystemConfig {
    inherit (nixpkgsSettings) overlays;
    modules = [
      {
        nixpkgs.hostPlatform = system;
        nixpkgs.config = nixpkgsSettings.config;
      }
      {
        # Local Nix settings. The nix.conf of the Determinate installer includes this file.
        # The caches are the numtide cache and the binary cache of the work CI.
        # filter-syscalls is off for builds that set setuid bits in the sandbox, such as Buildroot.
        environment.etc."nix/nix.custom.conf".text = ''
          trusted-users = root adam
          extra-substituters = http://reflex-lab-2:8080/reflex-ci https://cache.numtide.com
          extra-trusted-public-keys = reflex-ci:+oYIqfbOuinFn/QcFJvnZqrXzO7m9mENe5ndQFf+dMA= niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=
          extra-platforms = aarch64-linux
          filter-syscalls = false
        '';
      }
      config.flake.modules.systemManager.mullvad
      config.flake.modules.systemManager.outlook-pwa
      config.flake.modules.systemManager.wifi-hotspot
    ];
  };
}
