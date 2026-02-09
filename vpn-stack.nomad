variable update {
  type = bool
  default = false
}

job "vpn-stack" {
  datacenters = ["homelab"]
  type        = "service"

  group "downloaders" {
    count = 1

    network {
      mode = "bridge"
      port "gluetun" {
        to = 8000
      }
      port "qbit" {
        to = 8080
      }
      port "sabnzbd" {
        to = 8090
      }
    }

    # Task 1: Gluetun (VPN)
    task "gluetun" {
      driver = "docker"
      
      config {
        image = "qmcgaw/gluetun:latest"
        force_pull = var.update
        ports = ["gluetun"]
        devices = [
          {
            host_path = "/dev/net/tun"
            container_path = "/dev/net/tun"
          }
        ]
        volumes = [
          "/mnt/storage/vpn-stack/gluetun:/gluetun"
        ]
        privileged = true
      }

      template {
        data = <<-EOF
{{ with nomadVar "nomad/jobs/vpn-stack" }}
WIREGUARD_PRIVATE_KEY={{ .WIREGUARD_PRIVATE_KEY }}
{{ end }}
VPN_SERVICE_PROVIDER=nordvpn
VPN_TYPE=wireguard
SERVER_COUNTRIES=United States
DNS_ADDRESS=1.1.1.1
HTTP_CONTROL_SERVER_ADDRESS=:8000
HTTPPROXY=on
FIREWALL_OUTBOUND_SUBNETS=10.0.0.0/8,172.16.0.0/12,192.168.0.0/16
FIREWALL_INPUT_PORTS=8000,8080,8090
EOF
        destination = "secrets/gluetun.env"
        env         = true
      }

      service {
        name = "gluetun"
        port = "gluetun"
        tags = [
          "traefik.enable=true",
          "traefik.http.routers.gluetun.rule=Host(`gluetun.lab.sellingtron.com`)",
          "traefik.http.services.gluetun.loadbalancer.server.port=8000",
          "traefik.http.routers.gluetun.entrypoints=websecure",
          "traefik.http.routers.gluetun.tls.certresolver=letsencrypt"
        ]
        check {
            type     = "tcp"
            interval = "60s"
            timeout  = "15s"
            address_mode = "host"
        }
      }

      resources {
        cpu    = 500
        memory = 256
      }
    }

    # Task 2: Qbittorrent
    task "qbittorrent" {
      driver = "docker"

      config {
        image = "lscr.io/linuxserver/qbittorrent:latest"
        ports = ["qbit"]
        volumes = [
          "/mnt/storage/qbittorrent/config:/config",
          "/mnt/storage/downloads:/downloads"
        ]
      }

      env {
        PUID = "1000"
        PGID = "1000"
        TZ = "America/New_York"
        WEBUI_PORT = "8080"
      }

      service {
        name = "qbittorrent"
        port = "qbit"
        tags = [
          "traefik.enable=true",
          "traefik.http.routers.qbittorrent.rule=Host(`qbittorrent.lab.sellingtron.com`)",
          "traefik.http.routers.qbittorrent.entrypoints=websecure",
          "traefik.http.routers.qbittorrent.tls.certresolver=letsencrypt"
        ]
        check {
            type     = "script"
            name     = "qbit-health"
            command  = "/bin/sh"
            args     = ["-c", "curl -f http://localhost:8080 || exit 1"]
            interval = "60s"
            timeout  = "15s"
        }
      }

      resources {
        cpu    = 1000
        memory = 1024
      }
    }

    # Task 3: SABnzbd
    task "sabnzbd" {
      driver = "docker"

      config {
        image = "lscr.io/linuxserver/sabnzbd:latest"
        ports = ["sabnzbd"]
        volumes = [
          "/mnt/storage/sabnzbd/config:/config",
          "/mnt/storage/downloads:/downloads",
          "/mnt/storage/downloads/incomplete:/incomplete-downloads"
        ]
      }

      env {
        PUID = "1000"
        PGID = "1000"
        TZ = "America/New_York"
        WEBUI_PORT = "8090"
      }

      service {
        name = "sabnzbd"
        port = "sabnzbd"
        tags = [
          "traefik.enable=true",
          "traefik.http.routers.sabnzbd.rule=Host(`sabnzbd.lab.sellingtron.com`)",
          "traefik.http.routers.sabnzbd.entrypoints=websecure",
          "traefik.http.routers.sabnzbd.tls.certresolver=letsencrypt"
        ]
        check {
            type     = "script"
            name     = "sabnzbd-health"
            command  = "/bin/sh"
            args     = ["-c", "curl -f http://localhost:8090 || exit 1"]
            interval = "60s"
            timeout  = "15s"
        }
      }

      resources {
        cpu    = 1000
        memory = 1024
      }
    }
  }
}
