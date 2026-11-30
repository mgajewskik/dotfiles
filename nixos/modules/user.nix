{
  flake.modules.nixos.user =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.my.user = lib.mkOption {
        type = lib.types.nonEmptyStr;
        default = "mgajewskik";
        description = "Primary user for this host.";
      };

      config = {
        users.users.${config.my.user} = {
          isNormalUser = true;
          extraGroups = [ "wheel" ];
          shell = pkgs.zsh;
          linger = true;
        };
        programs.zsh.enable = true;
      };
    };
}
