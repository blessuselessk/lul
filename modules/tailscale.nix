{
  den.aspects.tailscale.nixos = {
    services.tailscale.enable = true;
    # Lets costacombat (no sudo) drive tailscaled from the DMS dankscale
    # widget: connect, log in, switch tailnets. Tailscale allows only one
    # operator; lessuseless was it before and still has sudo.
    services.tailscale.extraSetFlags = [ "--operator=costacombat" ];
    # Allow Tailscale traffic through the firewall (includes MagicDNS, DERP,
    # and direct peer connections). Without this, tailscale up succeeds but
    # packets from peers are silently dropped by the default INPUT REJECT rule.
    networking.firewall.trustedInterfaces = [ "tailscale0" ];
    # Tailscale's MagicDNS (--accept-dns) can only hand its DNS settings to
    # the system when systemd-resolved is running. Without it, *.ts.net
    # names don't resolve on this machine.
    services.resolved.enable = true;
    # Backup in case MagicDNS still isn't used (e.g. a browser with
    # "secure DNS" on skips the system resolver but still reads /etc/hosts).
    networking.hosts."100.93.253.124" = [ "openclaw-fly.tail279f5a.ts.net" ];
  };
}
