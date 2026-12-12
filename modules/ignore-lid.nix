# Manually started on laptops that need to keep working with the lid closed.
{
  flake.modules.homeManager.ignore-lid =
    { pkgs, ... }:
    {
      systemd.user.services.ignore-lid = {
        Unit.Description = "Keep the laptop awake when the lid closes";
        Service.ExecStart =
          "${pkgs.systemd}/bin/systemd-inhibit --what=handle-lid-switch "
          + "--mode=block --who=ignore-lid --why='Working with the lid closed' "
          + "${pkgs.coreutils}/bin/sleep infinity";
      };
    };
}
