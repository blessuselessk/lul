{ den, ... }:
{
  # age provides the `age` and `age-keygen` binaries gopass needs for its age
  # crypto backend. Initialise a new store with: gopass setup --crypto age
  #
  # gopass itself comes from gopass-spectre (built from gopass master, which
  # passkeys need), so this aspect includes it instead of installing
  # pkgs.gopass. Home Manager has no programs.gopass module, which is what
  # this file used to set.
  den.aspects.gopass = {
    includes = [ den.aspects.gopass-spectre ];

    homeManager = { pkgs, ... }: {
      home.packages = [ pkgs.age ];
    };
  };
}
