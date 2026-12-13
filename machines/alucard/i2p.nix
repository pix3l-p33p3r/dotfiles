{ ... }:

{
  # ───── I2P (i2pd C++ implementation) ─────
  # Anonymous overlay network. Sites end in `.i2p` (e.g., http://stats.i2p).
  # Used by:
  #   - LibreWolf "i2p" profile (HTTP proxy 127.0.0.1:4444)
  #   - any SOCKS5 client (127.0.0.1:4447) for non-HTTP I2P services
  #   - web console at http://127.0.0.1:7070 for tunnel monitoring / IPNS
  services.i2pd = {
    enable = true;

    # Free-form i2pd.conf. bandwidth is KBps and is also our throughput
    # ceiling. IPv4-only: campus / hotspot / mobile networks rarely route
    # IPv6, and that saves a peer-discovery timeout.
    settings = {
      bandwidth = 256;
      ipv4 = true;
      ipv6 = false;

      # Web console. Loopback only.
      http = {
        enabled = true;
        address = "127.0.0.1";
        port = 7070;
      };

      # HTTP proxy for browsing .i2p sites.
      httpproxy = {
        enabled = true;
        address = "127.0.0.1";
        port = 4444;
      };

      # SOCKS proxy for non-HTTP I2P services (irc, etc.).
      socksproxy = {
        enabled = true;
        address = "127.0.0.1";
        port = 4447;
      };
    };
  };

  # Extra hardening on top of the upstream unit. StateDirectory already
  # opens /var/lib/i2pd; ReadWritePaths keeps that path writable under
  # ProtectSystem=strict. RestrictAddressFamilies stays upstream's
  # AF_UNIX AF_INET AF_INET6 AF_NETLINK string so the two definitions merge.
  systemd.services.i2pd.serviceConfig = {
    NoNewPrivileges         = true;
    LockPersonality         = true;
    RestrictRealtime        = true;
    RestrictSUIDSGID        = true;
    ProtectClock            = true;
    ProtectKernelLogs       = true;
    ProtectControlGroups    = true;
    SystemCallArchitectures = "native";
    MemoryDenyWriteExecute  = true;
    PrivateMounts           = true;
    PrivateTmp              = true;
    ProtectHome             = true;
    ProtectKernelTunables   = true;
    ProtectKernelModules    = true;
    ProtectSystem           = "strict";
    ReadWritePaths          = [ "/var/lib/i2pd" ];
    RestrictNamespaces      = true;
  };
}
