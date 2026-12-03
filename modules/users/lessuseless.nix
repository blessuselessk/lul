{ den, ... }:
{
  # user aspect
  den.aspects.lessuseless = {
    includes = [
      den.batteries.define-user
      den.batteries.primary-user
      den.aspects.telegram
      den.aspects.ios
      den.aspects.grok-bot
      den.aspects.claude-desktop
      den.aspects.claude-settings
      den.aspects.ssh
      den.aspects.git
      den.aspects.github
      den.aspects.gopass
    ];

    # os-user battery (auto-activated) forwards this into
    # users.users.lessuseless, merging with what the batteries above set
    # (isNormalUser + home from define-user; wheel + networkmanager from
    # primary-user).
    user =
      { pkgs, ... }:
      let
        iDescriptor = pkgs.appimageTools.wrapType2 {
          pname = "iDescriptor";
          version = "0.5.0";
          src = pkgs.runCommand "iDescriptor-v0.5.0-Linux_x86_64.AppImage" {
            nativeBuildInputs = [ pkgs.unzip ];
          } ''
            unzip ${pkgs.fetchurl {
              url = "https://github.com/iDescriptor/iDescriptor/releases/download/v0.5.0/iDescriptor-v0.5.0-Linux_x86_64.AppImage.zip";
              hash = "sha256-zTCVL7wqe2POh/QxoE7PlNtF/mQgO/IOkNGVqXwHMYQ=";
            }} -d "$TMPDIR"
            cp "$TMPDIR/iDescriptor-v0.5.0-Linux_x86_64.AppImage" "$out"
            chmod +x "$out"
          '';
        };
      in
      {
        description = "lessuseless";
        # transmission: lets this user read /var/lib/transmission/Downloads
        # (group-owned, mode 750) via the symlink set up in
        # modules/transmission.nix. Group membership only takes effect
        # after this user logs in again.
        #
        # Deliberately no "audio": linger = true starts this user's
        # PipeWire at boot, and audio-group membership let it open
        # /dev/snd before anyone logged in and hold it exclusively - the
        # active seat user (bmc) then got no sinks or sources at all.
        # logind's uaccess and rtkit already cover audio device access and
        # realtime priority without needing this group.
        extraGroups = [ "input" "libvirtd" "transmission" "costacombat" ];
        packages = [
          iDescriptor
        ];
        # Keeps this user's systemd --user instance (and everything running
        # in it - claude-desktop-headless below, plus Claude Code sessions)
        # alive at boot regardless of whether lessuseless is the one
        # logged in at the console. Without this, `default.target` for
        # this user only starts on an actual interactive login, and stops
        # the moment it ends - so if aldair or vanya logs in at the
        # console instead, lessuseless's background services would never
        # start (or would die) rather than just running unseen.
        linger = true;
      };
  };
}
