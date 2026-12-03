{ inputs, ... }:
{
  flake-file.inputs.gopass-spectre = {
    url = "github:indeterminate-systems/gopass-spectre";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # gopass-spectre (indeterminate-systems/gopass-spectre): derives Spectre
  # passwords from settings kept in gopass. Its Home Manager module installs
  # the CLI plus gopass and gopass-jsonapi built from gopass master (passkeys
  # need both, and the nixpkgs releases don't have them yet).
  #
  # browser.enable writes the com.justwatch.gopass native messaging manifests
  # for Chromium, Chrome, Brave and Firefox, and links the passkey extension
  # to ~/.local/share/gopass-spectre/extension/{chromium,firefox}. Load it
  # from there with "Load unpacked" in the browser.
  #
  # The flake also exports this as Den aspects (its `denful` output, for
  # den.namespace). Importing the Home Manager module directly keeps this
  # file the same shape as the other aspects here.
  den.aspects.gopass-spectre.homeManager = { config, pkgs, ... }: {
    imports = [ inputs.gopass-spectre.homeManagerModules.default ];

    programs.gopass-spectre = {
      enable = true;
      browser.enable = true;
      # Prompt for the master secret and passkey confirmations with a GUI
      # pinentry, since the browser starts the host with no terminal.
      browser.pinentryPackage = pkgs.pinentry-gnome3;
    };

    # Chrome Dev (installed by web-browsers.nix) reads its manifests from
    # ~/.config/google-chrome-unstable, which the module's browser list
    # doesn't cover. Reuse the manifest it writes for stable Chrome.
    xdg.configFile."google-chrome-unstable/NativeMessagingHosts/com.justwatch.gopass.json".text =
      config.xdg.configFile."google-chrome/NativeMessagingHosts/com.justwatch.gopass.json".text;
  };
}
