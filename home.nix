{
  config,
  pkgs,
  lib,
  ...
}:
let
  c = config.lib.stylix.colors;
  f = config.stylix.fonts;
in
{
  home.username = "ShoweryCellar34";
  home.homeDirectory = "/home/ShoweryCellar34";
  home.stateVersion = "26.05";

  home.activation = {
    createFolders = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      $DRY_RUN_CMD mkdir -p $HOME/downloads
      $DRY_RUN_CMD mkdir -p $HOME/documents/repositories
      $DRY_RUN_CMD mkdir -p $HOME/pictures/screenshots
      $DRY_RUN_CMD mkdir -p $HOME/videos/captures
    '';
    gitSetup = config.lib.dag.entryAfter [ "writeBoundary" "sops-nix" ] ''
      mkdir -p ${config.home.homeDirectory}/.ssh
      gitEmail="$(${pkgs.git}/bin/git config --file ${config.sops.secrets.git_identity.path} --get user.email)"
      echo "$gitEmail $(cat ${
        config.sops.secrets."ssh/public".path
      })" > ${config.home.homeDirectory}/.ssh/allowed_signers
    '';
  };

  sops.defaultSopsFile = ./secrets/secrets.yaml;
  sops.age.keyFile = "/home/ShoweryCellar34/.config/sops/age/keys.txt";

  sops.secrets."ssh/public".path = "${config.home.homeDirectory}/.ssh/authorized_keys";
  sops.secrets.git_identity = { };

  home.packages = with pkgs; [
    noctalia

    neovim
    libnotify
    spotify

    wl-clipboard
    cliphist
    xwayland-satellite # waylandcraft uses this, not important

    hyprshutdown
    hyprpwcenter
  ];

  imports = [
    ./rclone.nix
    ./firefox.nix
  ];

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      # PDF
      "application/pdf" = "org.gnome.Evince.desktop";

      # Images -> LibreOffice Draw
      "image/png" = "libreoffice-draw.desktop";
      "image/jpeg" = "libreoffice-draw.desktop";
      "image/gif" = "libreoffice-draw.desktop";
      "image/bmp" = "libreoffice-draw.desktop";
      "image/tiff" = "libreoffice-draw.desktop";
      "image/webp" = "libreoffice-draw.desktop";
      "image/svg+xml" = "libreoffice-draw.desktop";
      "image/x-eps" = "libreoffice-draw.desktop";
      "image/vnd.microsoft.icon" = "libreoffice-draw.desktop";
      "image/x-wmf" = "libreoffice-draw.desktop";
      "image/x-emf" = "libreoffice-draw.desktop";

      # Writer
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document" = "libreoffice-writer.desktop";
      "application/msword" = "libreoffice-writer.desktop";
      "application/vnd.oasis.opendocument.text" = "libreoffice-writer.desktop";
      "application/rtf" = "libreoffice-writer.desktop";

      # Calc
      "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" = "libreoffice-calc.desktop";
      "application/vnd.ms-excel" = "libreoffice-calc.desktop";
      "application/vnd.oasis.opendocument.spreadsheet" = "libreoffice-calc.desktop";
      "text/csv" = "libreoffice-calc.desktop";

      # Impress
      "application/vnd.openxmlformats-officedocument.presentationml.presentation" = "libreoffice-impress.desktop";
      "application/vnd.ms-powerpoint" = "libreoffice-impress.desktop";
      "application/vnd.oasis.opendocument.presentation" = "libreoffice-impress.desktop";

      # Draw (native format)
      "application/vnd.oasis.opendocument.graphics" = "libreoffice-draw.desktop";

      # Other defaults
      "text/plain" = "mousepad.desktop";
      "video/mp4" = "vlc.desktop";
      "inode/directory" = "thunar.desktop";
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
    };
  };

  home.file.".config/gtk-3.0/bookmarks".text = ''
    file://${config.home.homeDirectory}/downloads downloads
    file://${config.home.homeDirectory}/documents documents
    file://${config.home.homeDirectory}/pictures pictures
    file://${config.home.homeDirectory}/videos videos
    file://${config.home.homeDirectory}/google-drive Google Drive
    file://${config.home.homeDirectory}/proton-drive Proton Drive
    file://${config.home.homeDirectory}/mega-drive MEGA Drive
  '';

  wayland.windowManager.hyprland = {
    enable = true;
    systemd.enable = false;
    extraLuaFiles."hyprland-config.lua" = {
      content = ./hyprland-config.lua;
    };
  };

  stylix.targets.vscode.enable = false;
  programs = {
    alacritty.enable = true;
    oh-my-posh.enable = true;
    vesktop.enable = true;
    prismlauncher.enable = true;

    bash = {
      enable = true;

      initExtra = ''
        fastfetch
      '';
      shellAliases = {
        nrs = "sudo time env NIXOS_SPECIALISATION=\"$NIXOS_SPECIALISATION\" sh -c 'nixos-rebuild boot --flake . && /nix/var/nix/profiles/system/\${NIXOS_SPECIALISATION:+specialisation/\${NIXOS_SPECIALISATION}/}bin/switch-to-configuration test'";
        nfu = "time nix flake update";
      };
    };

    noctalia = {
      enable = true;
      settings = lib.importTOML ./noctalia.toml;
    };

    git = {
      enable = true;

      signing = {
        signByDefault = true;
        key = config.sops.secrets."ssh/public".path;
      };
      settings = {
        init.defaultBranch = "main";
        gpg.format = "ssh";
        gpg.ssh.allowedSignersFile = "${config.home.homeDirectory}/.ssh/allowed_signers";
      };
      includes = [{
        # This is because we need username and email, but they are set at activation by sops-nix
        path = config.sops.secrets.git_identity.path;
      }];
    };

    gh = {
      enable = true;
      gitCredentialHelper.enable = true;

      settings = {
        git_protocol = "ssh";
      };
    };

    keepassxc = {
      enable = true;

      settings = {
        SSHAgent.Enabled = true;

        General = {
          BackupBeforeSave = true;
          UseAtomicSaves = true;
        };
        Browser = {
          CustomProxyLocation = "";
          Enabled = true;
        };
        GUI = {
          MinimizeOnClose = true;
          MinimizeToTray = true;
          ShowTrayIcon = true;
          TrayIconAppearance = "colorful";
        };
        PasswordGenerator = {
          AdditionalChars = "";
          AdvancedMode = true;
          Braces = true;
          Dashes = true;
          ExcludedChars = "";
          Length = 32;
          Logograms = true;
          Math = true;
          Punctuation = true;
          Quotes = true;
        };
        Security = {
          ClearSearch = true;
          HideTotpPreviewPanel = true;
          IconDownloadFallback = true;
          LockDatabaseIdle = true;
          LockDatabaseIdleSeconds = 600;
          LockDatabaseMinimize = false;
          LockDatabaseScreenLock = true;
          NoConfirmMoveEntryToRecycleBin = false;
          Security_HideNotes = true;
          QuickUnlock = false;
        };
      };
    };

    vscode = {
      enable = true;

      argvSettings = {
        password-store = "gnome-libsecret";
      };
    };
  };

  services = {
    wl-clip-persist = {
      enable = true;
      systemdTargets = [ "graphical-session.target" ];
    };

    wayvnc = {
      enable = true;
      autoStart = true;

      settings = {
        address = "127.0.0.1";
        port = 5900;
      };
    };

    udiskie = {
      enable = true;
      automount = true;
      notify = true;
      tray = "always";
    };

    gnome-keyring = {
      enable = true;

      components = [
        "pkcs11"
        "secrets"
      ];
    };

    cliphist = {
      enable = true;
      allowImages = true;
      systemdTargets = [ "graphical-session.target" ];
    };

    kanshi = {
      enable = true;

      settings = [
        {
          profile.name = "default";

          profile.outputs = [
            { criteria = "eDP-1"; }
          ];
        }
      ];
    };
  };

  home.sessionVariables = {
    SSH_AUTH_SOCK = "$XDG_RUNTIME_DIR/gcr/ssh";
    NIXOS_OZONE_WL = "1";
    MOZ_ENABLE_WAYLAND = "1";
    QT_QPA_PLATFORM = "wayland";
    LIBVIRT_DEFAULT_URI = "qemu:///system";
  };

  xdg.configFile."uwsm/env".source =
    "${config.home.sessionVariablesPackage}/etc/profile.d/hm-session-vars.sh";

  xdg.configFile."hypr/hyprtoolkit.conf".text = ''
    background = 0xFF${c.base00}
    base = 0xFF${c.base00}
    alternate_base = 0xFF${c.base01}

    text = 0xFF${c.base05}
    bright_text = 0xFF${c.base07}

    accent = 0xFF${c.base0D}
    accent_secondary = 0xFF${c.base0B}

    font_size = ${toString f.sizes.applications}
    h1_size = ${toString (f.sizes.applications + 8)}
    h2_size = ${toString (f.sizes.applications + 4)}
    h3_size = ${toString (f.sizes.applications + 2)}
  '';
}
