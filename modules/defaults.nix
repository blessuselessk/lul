{ lib, den, ... }:
{
  den.default.nixos.system.stateVersion = "26.05";
  den.default.homeManager.home.stateVersion = "26.05";

  # enable hm by default
  den.schema.user.classes = lib.mkDefault [ "homeManager" ];

  # A user aspect's `nixos` content stays with the user and does NOT reach
  # the host (den's behaviour after 2027-01-01, adopted early; see
  # https://github.com/denful/den/issues/694). If a user includes an aspect
  # that has system-level settings, include that aspect on the host too.
  den.migrations.user-host-content.acknowledged = true;

  # blanket allow, matching the ground-truth config (not a named allowlist,
  # so den.batteries.unfree doesn't fit here)
  den.default.nixos.nixpkgs.config.allowUnfree = true;
}
