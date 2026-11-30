{
  flake.modules.nixos.nix =
    { config, ... }:
    {
      nix.settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        auto-optimise-store = true;
      };
      nixpkgs.config.allowUnfree = true;

      programs.nh = {
        enable = true;
        clean = {
          enable = true;
          dates = "weekly";
          extraArgs = "--keep 10 --keep-since 14d --keep-one";
        };
        flake = "${config.users.users.${config.my.user}.home}/.local/share/chezmoi/nixos";
      };
    };
}
