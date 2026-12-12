# draw.io desktop diagram editor.
{
  flake.modules.homeManager.drawio =
    { pkgs, wrapGL, ... }:
    {
      home.packages = [ (wrapGL pkgs.drawio) ];
    };
}
