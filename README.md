# homelab-vpn-stack

VPN download stack: Gluetun (VPN) + qBittorrent + SABnzbd

## Architecture

- **Gluetun** — VPN container (NordVPN WireGuard) with HTTP control server
- **qBittorrent** — Torrent client (routes through Gluetun VPN)
- **SABnzbd** — Usenet client (routes through Gluetun VPN)

All three containers share the same network namespace via Nomad's bridge mode, ensuring download clients route through the VPN.

## URLs

- Gluetun Control: https://gluetun.lab.sellingtron.com
- qBittorrent: https://qbittorrent.lab.sellingtron.com
- SABnzbd: https://sabnzbd.lab.sellingtron.com

## Prerequisites

Secrets are stored in Infisical and synced to Nomad Variables:

```bash
# One-time sync (already done for this service)
/opt/homelab/scripts/infisical-sync.sh /vpn-stack nomad/jobs/vpn-stack
```

## Deployment

```bash
make deploy      # Deploy the stack
make update      # Deploy with forced image pull
make status      # Check job status
make logs-gluetun # Follow Gluetun logs
make vpn-ip      # Check current VPN IP
make validate    # Validate nomad syntax
```

## Data

Persistent data stored at:
- `/mnt/storage/vpn-stack/gluetun` — VPN config
- `/mnt/storage/qbittorrent/config` — qBittorrent config
- `/mnt/storage/sabnzbd/config` — SABnzbd config
- `/mnt/storage/downloads` — Download destination

## Secrets

The WireGuard private key is managed via:
1. **Infisical**: `/vpn-stack/WIREGUARD_PRIVATE_KEY`
2. **Nomad Variables**: `nomad/jobs/vpn-stack`
3. **Template block**: Injects at deploy time

To update the VPN key:
1. Update in Infisical UI
2. Run: `/opt/homelab/scripts/infisical-sync.sh /vpn-stack nomad/jobs/vpn-stack`
3. Restart: `make restart`
