{ lib, den, ... }:
{
  den.default.nixos.system.stateVersion = "26.05";
  den.default.homeManager.home.stateVersion = "26.05";

  # enable hm by default
  den.schema.user.classes = lib.mkDefault [ "homeManager" ];

  # Keep users' `nixos` content (e.g. a user aspect including den.aspects.ios)
  # landing on their host. Den currently does this through a transition
  # default that ends 2027-01-01 (https://github.com/denful/den/issues/694);
  # this makes it explicit.
  den.schema.host.includes = [ den.batteries.user-aspects ];

  # blanket allow, matching the ground-truth config (not a named allowlist,
  # so den.batteries.unfree doesn't fit here)
  den.default.nixos.nixpkgs.config.allowUnfree = true;
}
