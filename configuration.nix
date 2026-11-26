{
  config,
  lib,
  pkgs,
  ...
}:
let
  c = config.lib.stylix.colors.withHashtag;
  cursor = config.stylix.cursor;

  fillModeMap = {
    stretch = "stretch";
    fill = "crop";
    fit = "fit";
    center = "center";
    tile = "repeat";
  };

  # Thanks Claude
  vpnKillswitchScript = pkgs.writeShellScript "vpn-killswitch-dispatcher" ''
    set -eu
    [ "$1" = "wg-vpn" ] || exit 0

    NFT=${pkgs.nftables}/bin/nft
    LOGGER=${pkgs.util-linux}/bin/logger

    case "$2" in
      up)
        "$NFT" flush chain inet vpn_killswitch enforce
        "$NFT" add rule inet vpn_killswitch enforce drop
        "$LOGGER" -t vpn-killswitch "wg-vpn up: kill switch engaged"
        ;;
      down)
        "$NFT" flush chain inet vpn_killswitch enforce
        "$LOGGER" -t vpn-killswitch "wg-vpn down: kill switch disengaged"
        ;;
    esac
  '';
in
{
  imports = [
    ./hardware-configuration.nix
    ./specialisations.nix
  ];

  sops.defaultSopsFile = ./secrets/secrets.yaml;
  sops.age.keyFile = "/home/ShoweryCellar34/.config/sops/age/keys.txt";

  sops.secrets."wireguard/surfshark_private_key" = { };
  sops.secrets."wireguard/proton_usa_private_key" = { };

  sops.templates."wireguard-nm.env" = {
    owner = "root";
    mode = "0400";

    content = ''
      SURFSHARK_VPN_PRIVATE_KEY=${config.sops.placeholder."wireguard/surfshark_private_key"}
      PROTON_USA_VPN_PRIVATE_KEY=${config.sops.placeholder."wireguard/proton_usa_private_key"}
    '';
  };

  environment.systemPackages = with pkgs; [
    fastfetch
    wget
    btop
    sops
    age
    ssh-to-age
    git
    ntfs3g
    noctalia-greeter
    man-pages-posix
    # wl-clipboard # Waydroid needs this for clipboard sharing, maybe
  ];

  programs = {
    virt-manager.enable = true;
    dconf.enable = true;
    xfconf.enable = true;
    direnv.enable = true;
    gamemode.enable = true;
    gpu-screen-recorder.enable = true;

    nix-ld = {
      enable = true;

      # War Thunder
      # libraries = with pkgs; [
      #   libXrandr
      #   libX11
      #   gtk3
      #   glib
      #   libxkbcommon
      #   libXcursor
      #   vulkan-loader
      # ];
    };

    hyprland = {
      enable = true;
      withUWSM = true;
    };

    thunar = {
      enable = true;

      plugins = with pkgs; [
        thunar-archive-plugin
        thunar-media-tags-plugin
      ];
    };

    steam = {
      enable = true;
      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = true;
      gamescopeSession.enable = true;
    };
  };

  nixpkgs.config.allowUnfree = true;

  hardware = {
    graphics = {
      enable = true;
      enable32Bit = true;

      extraPackages = with pkgs; [
        intel-media-driver
        libva-vdpau-driver
        libvdpau-va-gl
      ];
    };

    nvidia = {
      modesetting.enable = true;
      open = true;
      nvidiaSettings = true;

      powerManagement = {
        enable = true;
        finegrained = true;
      };

      prime = {
        offload = {
          enable = true;
          enableOffloadCmd = true;
        };
        intelBusId = "PCI:0:2:0";
        nvidiaBusId = "PCI:1:0:0";
      };
    };

    bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
  };

  boot = {
    plymouth.enable = true;
    enableContainers = true;
    kernelPackages = pkgs.linuxPackages_zen;
    extraModprobeConfig = "options kvm_intel nested=1";

    extraModulePackages = [
      config.boot.kernelPackages.msi-ec
    ];
    kernelModules = [
      "ec_sys"
      "msi-ec"
      "ntsync"
    ];
    kernelParams = [
      "ec_sys.write_support=1"
      "splash"
      "quiet"
      "ipv6.disable=1"
    ];
    kernel.sysctl = {
      "net.ipv4.tcp_fin_timeout" = 5;
      "kernel.split_lock_mitigate" = 0;
      "vm.max_map_count" = 2147483642;
    };
    loader = {
      efi.canTouchEfiVariables = true;
      timeout = 5;

      limine = {
        enable = true;
        enableEditor = true;
        efiSupport = true;
        maxGenerations = 5;
      };
    };
  };

  virtualisation = {
    spiceUSBRedirection.enable = true;

    libvirtd = {
      enable = true;
      nss.enableGuest = true;
      dbus.enable = true;

      qemu = {
        runAsRoot = true;
        swtpm.enable = true;

        vhostUserPackages = with pkgs; [
          virtiofsd
        ];
      };
    };
    waydroid = {
      enable = true;
      package = pkgs.waydroid-nftables;
    };
  };

  # System Services
  services = {
    power-profiles-daemon.enable = true;
    gnome.gnome-keyring.enable = true;
    udisks2.enable = true;
    gvfs.enable = true;
    tumbler.enable = true;

    udev.extraRules = ''
      KERNEL=="ntsync", MODE="0660", TAG+="uaccess"
    '';

    upower = {
      enable = true;
      percentageLow = 20;
      percentageCritical = 10;
      percentageAction = 5;
      criticalPowerAction = "Hibernate";
    };

    logind.settings.Login = {
      HandleLidSwitch = "lock";
      HandlePowerKey = "poweroff";
    };

    xserver.videoDrivers = [
      "modesetting"
      "nvidia"
    ];

    printing = {
      enable = true;
      cups-pdf.enable = true;
      openFirewall = true;

      drivers = with pkgs; [
        cups-filters
        gutenprint
        gutenprintBin
        hplip
        hplipWithPlugin
        brlaser
        splix
        samsung-unified-linux-driver
        postscript-lexmark
        cnijfilter2
      ];
    };

    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };

    avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };

    openssh = {
      enable = true;

      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
      };
    };

    i2pd = {
      enable = true;

      settings = {
        port = 4443;
        bandwidth = 2048;
        ipv6 = false;
        upnp.enabled = true;

        addressbook.subscriptions = [
          "http://reg.i2p/export/hosts-all.txt"
        ];
      };

      serverTunnels = {
        web = {
          type = "http";
          host = "127.0.0.1";
          port = 8080;
          keys = "web.dat";
        };
        ssh = {
          type = "server";
          host = "127.0.0.1";
          port = 22;
          keys = "ssh.dat";
        };
      };
    };

    displayManager.noctalia-greeter = {
      enable = true;

      settings = {
        appearance = {
          scheme = "Synced";
          theme_mode = if config.stylix.polarity == "dark" then "dark" else "light";
          font_family = config.stylix.fonts.sansSerif.name;

          palette = {
            primary = c.base0D;
            on_primary = c.base00;
            secondary = c.base0E;
            on_secondary = c.base00;
            tertiary = c.base0C;
            on_tertiary = c.base00;
            error = c.base08;
            on_error = c.base00;
            surface = c.base00;
            on_surface = c.base05;
            surface_variant = c.base01;
            on_surface_variant = c.base04;
            outline = c.base03;
            shadow = c.base00;
            hover = c.base0C;
            on_hover = c.base00;
          };

          wallpaper = {
            path = toString config.stylix.image;
            fill_mode = fillModeMap.${config.stylix.imageScalingMode};
          };
        };

        keyboard = {
          layout = config.services.xserver.xkb.layout or "us";
        };

        cursor = {
          theme = cursor.name;
          size = cursor.size;
          path = "${cursor.package}/share/icons";
        };
      };
    };

    monero = {
      enable = true;
      prune = true;
    };
  };

  systemd.services.simple-http-server = {
    description = "Simple Embedded HTTP Server for I2P";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    
    script = ''
      # Create a temporary directory in memory for the session
      cd $(mktemp -d)
      
      # Embed your HTML file right here
      cat << 'EOF' > index.html
      <!DOCTYPE html>
      <html>
      <head><title>Hello I2P</title></head>
      <body><h1>yo.</h1></body>
      </html>
      EOF

      # Start the Python web server
      ${pkgs.python3}/bin/python3 -m http.server 8080 --bind 127.0.0.1
    '';
  };

  # Security Settings
  security = {
    rtkit.enable = true;

    pam = {
      services.greetd.enableGnomeKeyring = true;
    };
    polkit = {
      enable = true;
      enablePkexecWrapper = true;
    };
  };

  users.users = {
    root.initialHashedPassword = "$6$3xQHg.z6Th9A2icC$iEecD2fzJ5G3C4TqRVKDQf6mcGUmzlSol8xXwOhFSXEPeBVNA6XuejDlNAauyBBSJ0nV36HswaulFhlwsVMnf";

    ShoweryCellar34 = {
      isNormalUser = true;

      extraGroups = [
        "wheel"
        "networkmanager"
        "libvirtd"
      ];
      packages = with pkgs; [
        brightnessctl
        playerctl
        kdePackages.ark
        gamescope
        mangohud
        whatsapp-electron
        vlc
        mousepad
        qbittorrent
        tor-browser
        wine
        vulkan-tools
        gparted-full
        rar
        unrar
        monero-gui
        i2pd-tools
        remmina
        session-desktop
        jami
        webcamoid
        libreoffice-qt
        hunspell
        hunspellDicts.en_US
        evince
      ];
    };
  };

  # Network Settings
  networking = {
    hostName = "MSI-Katana-15-B13V-NixOS";
    nftables.enable = true;

    # Kill switch table. The `enforce` chain is empty (no-op) until the NM
    # dispatcher script adds a `drop` rule while wg-vpn is up.
    nftables.tables.vpn_killswitch = {
      family = "inet";
      content = ''
        chain output {
          type filter hook output priority 0; policy accept;

          oifname { "lo", "wg-vpn", "virbr0", "waydroid0" } accept
          udp dport { 51820, 67, 68 } accept

          jump enforce
        }

        chain enforce {
        }
      '';
    };

    networkmanager = {
      enable = true;

      dispatcherScripts = [{
        type = "basic";
        source = vpnKillswitchScript;
      }];

      ensureProfiles = {
        environmentFiles = [ config.sops.templates."wireguard-nm.env".path ];

        profiles = {
          surfshark-auckland = {
            connection = {
              id = "Surfshark Auckland";
              type = "wireguard";
              interface-name = "wg-vpn";
              autoconnect = false;
            };
            wireguard = {
              private-key = "$SURFSHARK_VPN_PRIVATE_KEY";
            };
            "wireguard-peer.xv8P19y0m9ojrLelCaPzGtaVv7tlPzLgZxvAD7lpYDg=" = {
              endpoint = "nz-akl.prod.surfshark.com:51820";
              allowed-ips = "0.0.0.0/0";
              persistent-keepalive = "25";
            };
            ipv4 = {
              method = "manual";
              address1 = "10.14.0.2/16";
              dns = "162.252.172.57;149.154.159.92";
              never-default = false;
            };
            ipv6.method = "disabled";
          };
          surfshark-san-francisco = {
            connection = {
              id = "Surfshark San Francisco";
              type = "wireguard";
              interface-name = "wg-vpn";
              autoconnect = false;
            };
            wireguard = {
              private-key = "$SURFSHARK_VPN_PRIVATE_KEY";
            };
            "wireguard-peer.7SpGSSI78hf8jy689ec5Ql0/Gsq0LLHDmjEFsGUWl1k=" = {
              endpoint = "us-sfo.prod.surfshark.com:51820";
              allowed-ips = "0.0.0.0/0";
              persistent-keepalive = "25";
            };
            ipv4 = {
              method = "manual";
              address1 = "10.14.0.2/16";
              dns = "162.252.172.57;149.154.159.92";
              never-default = false;
            };
            ipv6.method = "disabled";
          };
          surfshark-sydney = {
            connection = {
              id = "Surfshark Sydney";
              type = "wireguard";
              interface-name = "wg-vpn";
              autoconnect = false;
            };
            wireguard = {
              private-key = "$SURFSHARK_VPN_PRIVATE_KEY";
            };
            "wireguard-peer.Y5KM9kHdM0upMsIJWUQquOY1RgkWX69AHw/Dl5KyIk4=" = {
              endpoint = "au-syd.prod.surfshark.com:51820";
              allowed-ips = "0.0.0.0/0";
              persistent-keepalive = "25";
            };
            ipv4 = {
              method = "manual";
              address1 = "10.14.0.2/16";
              dns = "162.252.172.57;149.154.159.92";
              never-default = false;
            };
            ipv6.method = "disabled";
          };

          proton-usa-endpoint = {
            connection = {
              id = "Proton USA";
              type = "wireguard";
              interface-name = "wg-vpn";
              autoconnect = false;
            };
            wireguard = {
              private-key = "$PROTON_USA_VPN_PRIVATE_KEY";
            };
            "wireguard-peer.gucaLaM/mgJQbHVvnZNtW+1L4Mi7E2mtTMrhS0K4miU=" = {
              endpoint = "146.70.230.146:51820";
              allowed-ips = "0.0.0.0/0;::/0";
              persistent-keepalive = "25";
            };
            ipv4 = {
              method = "manual";
              address1 = "10.2.0.2/32";
              dns = "10.2.0.1";
              never-default = false;
            };
            ipv6.method = "disabled";
          };
        };
      };
    };

    firewall = {
      enable = true;
      checkReversePath = "loose";

      trustedInterfaces = [
        "lo"
        "waydroid0"
        "virbr0"
      ];
      allowedTCPPorts = [
        4443
      ];
      allowedUDPPorts = [
        4443
      ];
    };
  };

  stylix = {
    enable = true;
    polarity = "dark";
    base16Scheme = "${pkgs.base16-schemes}/share/themes/ayu-dark.yaml";
    image = ./dark-background.png;

    icons = {
      enable = true;
      package = pkgs.papirus-icon-theme;
      dark = "Papirus-Dark";
      light = "Papirus-Light";
    };

    cursor = {
      package = pkgs.phinger-cursors;
      name = "phinger-cursors-light";
      size = 24;
    };

    fonts = {
      monospace = {
        package = pkgs.nerd-fonts.jetbrains-mono;
        name = "JetBrainsMono Nerd Font";
      };
      sansSerif = {
        package = pkgs.dejavu_fonts;
        name = "DejaVu Sans";
      };
      serif = {
        package = pkgs.dejavu_fonts;
        name = "DejaVu Serif";
      };
      emoji = {
        package = pkgs.noto-fonts-color-emoji;
        name = "Noto Color Emoji";
      };
      sizes = {
        applications = 14;
        terminal = 8;
        desktop = 10;
        popups = 10;
      };
    };
  };

  time.timeZone = "Pacific/Auckland";

  i18n = {
    defaultLocale = "en_NZ.UTF-8";

    extraLocaleSettings = {
      LC_ADDRESS = "en_NZ.UTF-8";
      LC_IDENTIFICATION = "en_NZ.UTF-8";
      LC_MEASUREMENT = "en_NZ.UTF-8";
      LC_MONETARY = "en_NZ.UTF-8";
      LC_NAME = "en_NZ.UTF-8";
      LC_NUMERIC = "en_NZ.UTF-8";
      LC_PAPER = "en_NZ.UTF-8";
      LC_TELEPHONE = "en_NZ.UTF-8";
      LC_TIME = "en_NZ.UTF-8";
    };
  };

  xdg.portal = {
    enable = true;

    extraPortals = [
      pkgs.xdg-desktop-portal-gtk
      # xdg-desktop-portal-hyprland is pulled in automatically by programs.hyprland
    ];
    config.common.default = [
      "hyprland"
      "gtk"
    ];
  };

  nix.settings = {
    auto-optimise-store = true;

    experimental-features = [
      "nix-command"
      "flakes"
    ];
    trusted-users = [
      "root"
      "@wheel"
    ];
  };

  documentation = {
    enable = true;
    doc.enable = true;
    info.enable = true;
    nixos.enable = true;
    dev.enable = true;

    man = {
      enable = true;
      cache.enable = true;
    };
  };

  system.stateVersion = "26.05";
}
