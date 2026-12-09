{
  modulesPath,
  lib,
  config,
  pkgs,
  venikx-site,
  kevinthebard-site,
  braindump,
  ...
}@args:
let
  domainName = "venikx.com";
  photographyDomainName = "kevinthebard.com";

  imaginaryAddr = "127.0.0.1:8088";
  sourceFolderAddr = "127.0.0.1:8889";

  imaginaryProxy = site: ''
    # imaginary decodes POST bodies regardless of allowed-origins
    limit_except GET { deny all; }

    # Only the widths kevinthebard.com asks for (CDN_WIDTHS in its
    # src/components/cdn.ts) and plain file names. Any other width would make
    # imaginary render a new variant that both caches then keep. The trailing
    # "?" drops the visitor's query string, which nginx appends otherwise, so
    # imaginary never sees height, quality, blur and the like.
    rewrite "^/images/(?P<img_width>320|480|640|960|1280|1920|2560)/(?P<img_file>[a-z0-9-]+\.(?:jpe?g|png|webp))$" /resize?width=$img_width&url=http://${sourceFolderAddr}/${site}/$img_file$img_type? break;
    return 404;

    proxy_pass http://${imaginaryAddr};
    # A missing source file gets the site's 404 page instead of imaginary's JSON.
    proxy_intercept_errors on;

    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;

    proxy_cache images;
    proxy_cache_key "$host$uri$is_args$args$img_type";
    proxy_cache_valid 200 24h;

    add_header Cache-Control "public, max-age=2592000";
  '';

  # Cache policy for both Astro sites.
  astroSiteLocations = {
    # HTML, feeds, sitemap: Cloudflare keeps a copy for a day, browsers
    # revalidate every visit (a cheap 304 from Cloudflare).
    "/".extraConfig = ''
      add_header Cache-Control "public, max-age=0, must-revalidate, s-maxage=86400";
    '';

    # Astro names these by content hash, so they never change in place.
    "/_astro/".extraConfig = ''
      add_header Cache-Control "public, max-age=31536000, immutable";
    '';

    # error_page serves this for every 404. Without a header of its own,
    # Cloudflare's month-long browser TTL lands on 404s for image URLs, so an
    # image requested before its upload stays missing for that browser.
    "= /404.html".extraConfig = ''
      add_header Cache-Control "no-store" always;
    '';

    "/images/".extraConfig = imaginaryProxy "kevinthebard";
  };
in
{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
    (modulesPath + "/profiles/qemu-guest.nix")

    ../../profiles/base.nix
    ../../modules/nginx.nix
    ./disk-config.nix
    ./hardware-configuration.nix
  ];
  system.stateVersion = "25.05";

  boot.loader.grub = {
    # no need to set devices, disko will add all devices that have a EF02 partition to the list already
    # devices = [ ];
    efiSupport = true;
    efiInstallAsRemovable = true;
  };

  security.acme = {
    acceptTerms = true;
    defaults.webroot = "/var/lib/acme/acme-challenge/";
    defaults.email = "late.cart8979@${domainName}";
    certs = {
      "${domainName}" = {
        group = config.services.nginx.group;
        extraDomainNames = [
          "status.${domainName}"
          "www.${domainName}"
        ];
      };
      "${photographyDomainName}" = {
        group = config.services.nginx.group;
      };
    };
  };

  networking.firewall.allowedTCPPorts = [
    config.services.nginx.defaultHTTPListenPort
    config.services.nginx.defaultSSLListenPort
  ];

  services.nginx = {
    enable = true;

    virtualHosts."${photographyDomainName}" = {
      root = kevinthebard-site.packages.${pkgs.system}.default;
      forceSSL = true;
      useACMEHost = "${photographyDomainName}";
      extraConfig = ''
        limit_req zone=general burst=20 nodelay;
        error_page 404 /404.html;
      '';

      locations = astroSiteLocations;
    };

    virtualHosts."${domainName}" = {
      root = venikx-site.packages.${pkgs.system}.default.overrideAttrs {
        BRAINDUMP_DIR = braindump;
      };
      forceSSL = true;
      useACMEHost = "${domainName}";
      extraConfig = ''
        limit_req zone=general burst=20 nodelay;
        error_page 404 /404.html;
      '';

      locations = astroSiteLocations;
    };

    virtualHosts."www.${domainName}" = {
      forceSSL = true;
      useACMEHost = "${domainName}";
      globalRedirect = domainName;
    };

    virtualHosts."status.${domainName}" = {
      forceSSL = true;
      useACMEHost = "${domainName}";
      extraConfig = ''
        limit_req zone=general burst=20 nodelay;
      '';
      locations = {
        "/" = {
          proxyPass = "http://127.0.0.1:${toString config.services.gatus.settings.web.port}";
          recommendedProxySettings = true;
        };
      };
    };

    appendHttpConfig = ''
      map $uri $img_type {
        default "";
        "~*\.webp$" "&type=webp";
        "~*\.jpe?g$" "&type=jpeg";
        "~*\.png$" "&type=png";
      }

      map $uri $uri_base {
        "~^(.+)\.[^.]+$" $1;
        default $uri;
      }

      proxy_cache_path /var/cache/nginx/images
        levels=1:2
        keys_zone=images:50m
        inactive=24h
        max_size=10g;

      server {
        listen ${sourceFolderAddr};
        root /srv/cdn;

        location / {
          try_files $uri $uri_base.jpg $uri_base.jpeg $uri_base.png $uri_base.webp =404;
        }
      }
    '';

  };

  services.imaginary = {
    enable = true;
    address = "127.0.0.1";
    port = 8088;
    settings = {
      return-size = true;
      concurrency = 8;
      enable-url-source = true;
      allowed-origins = "http://${sourceFolderAddr}";
    };
  };

  services.gatus = {
    enable = true;
    settings = {
      storage = {
        type = "sqlite";
        path = "/var/lib/gatus/data.db";
      };
      endpoints = [
        {
          name = "developer-site";
          url = "https://venikx.com";
          interval = "1h";
          conditions = [
            "[STATUS] == 200"
            "[RESPONSE_TIME] < 500"
          ];
        }
        {
          name = "photography-site";
          url = "https://kevinthebard.com";
          interval = "1h";
          conditions = [
            "[STATUS] == 200"
            "[RESPONSE_TIME] < 500"
          ];
        }
      ];
    };
  };

  # fetch-image-metadata in kevinthebard.com reads image sizes here, so only
  # exiftool's JSON crosses the network, not the images.
  environment.systemPackages = [ pkgs.exiftool ];

  users.users.cdn-sync = {
    isSystemUser = true;
    group = config.services.nginx.group;
    home = "/srv/cdn";
    createHome = true;
    homeMode = "750";
    shell = pkgs.bash;
    openssh.authorizedKeys.keys = [
      ''command="${pkgs.rrsync}/bin/rrsync /srv/cdn",restrict ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQDcKD2ZNwTdJr5Tn1iFBQJTMw6m+ABHXXDVy7blAKma2qoZi4gMIsAFY3Z5/BU9Kt/+IDK2flnjFYMP5DeiKburCNOwZSTKZnXRGu+U+KH7px2aS/fLPPP8yvW25gkIab1Fn2LASEySFLdVq3sW0vvWslY+9RTI/3Gnk9h7zxzGbgS5OWaJ7ehcVpb+1dd4r/a5ZkquvQW/hZmsM6l/1d7VTK49oq8BWi/emkn83rhUA/Dy8Xw2+oZm7tqA2D98fJoi+bBZKHavpk588CKNWG9aOnr6VFQPBez6Kvig8qQhWgbLulkydvBuEEFEGOIK6BgrlXwa42p4qmErAnZZ0R938nephlFrZ7GmElGR2WOhfwOh/ySKroKrLHcDl3i0zdqO/fXetdMA8DbxYPNAJVt8MdjByENHA0PzGAq0Uk2re5sk2s3uiKu6H/EBdCclRPbz+FrwuaO0Kd1W4Af2MMD0FvtDR2rR7EgA0LdTQCXnvx76lOZUZ6u0fIe+7BkmIIs= root@truenas''
    ];
  };

  #age.secrets.secret1.rekeyFile = ../../../secret1.age;
  #services.paperless.enable = true;
  #services.paperless.passwordFile = config.age.secrets.secret1.path;

  #age.rekey = {
  #  hostPubkey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICSnrzlrR9ow0TiDNkgjWgRJsFfXc7rxffURXnTfpxZ+";
  #  storageMode = "local";
  #  masterIdentities = [ "/home/venikx/.ssh/agenix-rekey-thick-yubikey.txt" ];
  #  localStorageDir = ./. + "/secrets/rekeyed/${config.networking.hostName}";
  #};
}
