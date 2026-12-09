# Small Office Homelab

This is my home lab, set up the way a small office could use it to share files and let people work from home. It runs on two small computers: a Raspberry Pi 5 as a file server and a Rock Pi 4B+ as a VPN gateway.

## The problem

A lot of small businesses can't pay for a big IT setup. To let people get to files from home, they end up opening ports on their router or putting work files in personal cloud accounts, which isn't very secure. I wanted to see if I could do it properly with cheap hardware and free software.

## What it does

- The file server (Pi 5 with a 2 TB NVMe drive) runs Samba. Each shared folder only lets in the people I give access to.
- The VPN gateway (Rock Pi) runs WireGuard. When I'm away from home I turn on the WireGuard app and I can reach my files like I'm on my home network. Only one port is open on my router.
- Every night at 3:30 AM the Rock Pi backs up its ZeroTier controller (a second VPN I host) to the file server. Backups older than 30 days get deleted.

## How to set it up

Follow the guides in the `docs` folder in order:

1. [File server](docs/1-file-server.md)
2. [VPN gateway](docs/2-vpn-gateway.md)
3. [Nightly backups](docs/3-backups.md)

The example config files are in `config` and the backup script is in `scripts`.

![Network diagram](docs/network-diagram.png)

## Notes

- I left out all my passwords, keys and my DuckDNS address. The config files use placeholders like `YOUR_SERVER_PRIVATE_KEY` instead.
- The 192.168.2.x and 10.8.0.x addresses are just my private home network addresses.
- My shares are called `private`, `joint`, `familyFolder` and `friendsFolder`. In an office these would be something like admin files, managers, a team folder and a company-wide folder.

## Hardware

- Raspberry Pi 5 with a 2 TB NVMe drive on an M.2 HAT (file server, 192.168.2.30)
- Rock Pi 4B+ running Armbian on its built-in eMMC (VPN gateway, 192.168.2.40)
- My home router, with UDP port 51820 forwarded to the Rock Pi

Made by Alexandre Huycke-Chenette for CARE10 at St. Lawrence College.
