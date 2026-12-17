{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.archivebox;

  inherit (lib)
    literalExpression
    mkEnableOption
    mkIf
    mkOption
    mkPackageOption
    types
    ;

  # Only pass a server argument for an explicit listen option. Otherwise
  # ArchiveBox reads BIND_ADDR from its own configuration.
  explicitBind = cfg.listenAddress != null || cfg.port != null;
  listenAddress = lib.defaultTo "127.0.0.1" cfg.listenAddress;
  port = lib.defaultTo 5797 cfg.port;
  bind = "${listenAddress}:${toString port}";
  proxyAddress = if explicitBind then bind else lib.defaultTo bind (cfg.settings.BIND_ADDR or null);

  # Build the final archivebox package with any user-supplied extra packages
  finalPackage = cfg.package.override {
    extraPackages = cfg.extraPackages;
  };
in
{
  options.services.archivebox = {
    enable = mkEnableOption "ArchiveBox, open source self-hosted web archiving";

    package = mkPackageOption pkgs "archivebox" { };

    dataDir = mkOption {
      type = types.str;
      default = "/var/lib/archivebox";
      description = "Directory where ArchiveBox stores its data (DATA_DIR).";
    };

    listenAddress = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = "IP address to bind the ArchiveBox server to.";
    };

    port = mkOption {
      type = types.nullOr types.port;
      default = null;
      description = "Port for the ArchiveBox server to listen on.";
    };

    extraPackages = mkOption {
      type = types.functionTo (types.listOf types.package);
      default = _: [ ];
      defaultText = literalExpression "python3Packages: []";
      example = literalExpression ''
        python3Packages: with python3Packages; [
          # Example: a custom abx-compatible plugin
          my-archivebox-plugin
        ]
      '';
      description = ''
        Additional Python packages to include in the ArchiveBox environment.

        This is the primary mechanism for adding
        [abx-compatible plugins](https://github.com/ArchiveBox/abx-plugins)
        to ArchiveBox. Plugins are Python packages that implement `abxbus` hooks
        and are auto-discovered when importable by the ArchiveBox process.

        The function receives the Python package set and must return a list of packages.
        For example:
        ```nix
        services.archivebox.extraPackages = ps: with ps; [ my-plugin ];
        ```
      '';
    };

    settings = mkOption {
      type = types.attrsOf (
        types.nullOr (
          types.oneOf [
            types.bool
            types.int
            types.str
          ]
        )
      );
      default = { };
      description = ''
        ArchiveBox configuration passed as environment variables to the service.

        Settings use the same names as their environment variable counterparts.
        See the [ArchiveBox configuration wiki](https://github.com/ArchiveBox/ArchiveBox/wiki/Configuration)
        and `archivebox/config/` in the upstream source for all available options.

        Secrets (`SECRET_KEY`, `ADMIN_USERNAME`, `ADMIN_PASSWORD`, etc.) should be
        set via {option}`services.archivebox.environmentFile` instead.
      '';
    };

    environmentFile = mkOption {
      type = types.nullOr types.path;
      default = null;
      description = ''
        Path to an environment file that provides additional variables to the ArchiveBox service.

        Use this for secrets that must not appear in the Nix store, such as:
        - `SECRET_KEY=<random string>`
        - `ADMIN_USERNAME=admin`
        - `ADMIN_PASSWORD=<password>`
        - `SEARCH_BACKEND_PASSWORD=<sonic password>`

        The file must contain `KEY=value` pairs, one per line.
      '';
    };

    nginx = {
      enable = mkOption {
        type = types.bool;
        default = false;
        description = ''
          Configure nginx as a reverse proxy for ArchiveBox.

          When enabled, an nginx virtual host is created at
          {option}`services.archivebox.nginx.domain` that proxies to the local
          ArchiveBox server.

          For the `safe-subdomains-fullreplay` security mode you will also
          need a wildcard DNS entry (`*.domain`) pointing to the same host so that
          snapshot subdomains resolve correctly.
        '';
      };

      domain = mkOption {
        type = types.str;
        default = "";
        example = "archivebox.example.com";
        description = ''
          Primary domain name for the ArchiveBox nginx virtual host.

          When using `safe-subdomains-fullreplay` mode, wildcard DNS
          (`*.''${domain}`) must also resolve to this host.
        '';
      };
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.nginx.enable -> cfg.nginx.domain != "";
        message = "services.archivebox.nginx.domain must be set when services.archivebox.nginx.enable is true";
      }
    ];

    users.users.archivebox = {
      isSystemUser = true;
      group = "archivebox";
      home = cfg.dataDir;
      createHome = true;
    };
    users.groups.archivebox = { };

    systemd.services.archivebox = {
      description = "ArchiveBox self-hosted web archiving service";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];

      # WorkingDirectory selects the collection. Export only settings the
      # administrator supplied so ArchiveBox owns the defaults.
      environment = lib.mapAttrs (
        _: value: if builtins.isBool value then lib.boolToString value else toString value
      ) (lib.filterAttrs (_: value: value != null) cfg.settings);

      serviceConfig = {
        User = "archivebox";
        Group = "archivebox";
        WorkingDirectory = cfg.dataDir;
        StateDirectory = lib.mkIf (cfg.dataDir == "/var/lib/archivebox") "archivebox";
        StateDirectoryMode = "0750";

        EnvironmentFile = lib.mkIf (cfg.environmentFile != null) cfg.environmentFile;

        ExecStartPre = "${lib.getExe finalPackage} init --quick";
        ExecStart =
          "${lib.getExe finalPackage} server" + lib.optionalString explicitBind " ${lib.escapeShellArg bind}";
        Restart = "on-failure";
        RestartSec = "5s";

        # Hardening options
        CapabilityBoundingSet = "";
        NoNewPrivileges = true;
        PrivateDevices = true;
        PrivateIPC = true;
        ProtectClock = true;
        ProtectControlGroups = true;
        ProtectHome = true;
        ProtectHostname = true;
        ProtectKernelLogs = true;
        ProtectKernelModules = true;
        ProtectKernelTunables = true;
        ProtectProc = "invisible";
        # ArchiveBox's process metadata uses psutil to read /proc/stat when
        # starting the server. Keep other processes hidden while exposing
        # the system-wide proc files it needs.
        ProcSubset = "all";
        RestrictAddressFamilies = [
          "AF_UNIX"
          "AF_INET"
          "AF_INET6"
          "AF_NETLINK"
        ];
        RestrictRealtime = true;
        LockPersonality = true;
        SystemCallFilter = [
          "@system-service"
          # abxpkg drops child installers to the service identity with
          # setuid/setresuid, and supervisor chowns its control socket. The
          # service has no capabilities, so these cannot gain privileges.
          "@privileged"
          # Chromium's V8 uses memory protection keys, and its crashpad
          # handler attaches to the browser with ptrace.
          "pkey_alloc"
          "pkey_free"
          "pkey_mprotect"
          "ptrace"
        ];
        # Fail unexpected syscalls instead of killing the process with SIGSYS.
        SystemCallErrorNumber = "EPERM";
        SystemCallArchitectures = "native";

        # Chrome-based extractors use kernel namespaces and execute writable memory;
        # these two options must remain disabled for Chromium to function
        MemoryDenyWriteExecute = false;
        RestrictNamespaces = false;
      };
    };

    services.nginx = mkIf cfg.nginx.enable {
      enable = true;
      virtualHosts.${cfg.nginx.domain} = {
        locations."/" = {
          proxyPass = "http://${proxyAddress}";
          proxyWebsockets = true;
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
          '';
        };
      };
    };
  };

  meta.maintainers = with lib.maintainers; [ philocalyst ];
}
