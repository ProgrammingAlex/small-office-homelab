# 2. VPN gateway (Rock Pi 4B+ + WireGuard)

The VPN gateway lets staff reach the office network from anywhere, as if they were in the building. The router opens **one** port for it, and nothing else in the office is exposed to the internet.

**Everything on this page is done on the VPN gateway (Rock Pi)** unless it says otherwise.

## Before you start

- Armbian (Debian) installed on the Rock Pi's built-in eMMC, with SSH turned on. See "What went wrong" at the bottom before you flash it.
- Plugged into the router with an ethernet cable, with a static IP (this guide uses `192.168.2.40`)
- Access to the router's admin page

## Step 1: Install WireGuard

```bash
sudo apt update
sudo apt install -y wireguard qrencode
```

## Step 2: Turn on packet forwarding

This lets the gateway pass traffic from the VPN to the office LAN:

```bash
echo "net.ipv4.ip_forward=1" | sudo tee /etc/sysctl.d/99-wireguard.conf
sudo sysctl --system
```

## Step 3: Find the ethernet interface name

```bash
ip route | grep default
```

The word after `dev` is the interface. On the Rock Pi it's `end0`. On other boards it's often `eth0`.

## Step 4: Generate keys

Every device gets its own key pair. **Private keys never leave the device they're made for and never go in Git.**

```bash
sudo -i
cd /etc/wireguard
umask 077
wg genkey | tee server.key | wg pubkey > server.pub
wg genkey | tee staff1-laptop.key | wg pubkey > staff1-laptop.pub
```

## Step 5: Create the gateway config

Create `/etc/wireguard/wg0.conf` based on [`config/wg0.conf.example`](../config/wg0.conf.example). Paste in the real keys from step 4.

- The VPN uses its own address range, `10.8.0.0/24`, so it can't clash with anyone's home network.
- Each person is a `[Peer]` with their own public key and their own VPN address.
- `MASQUERADE` makes VPN traffic look like it comes from the gateway, so the file server needs no extra routes.

## Step 6: Start it

```bash
systemctl enable --now wg-quick@wg0
wg
exit
```

`wg` should list the interface and each peer without errors.

## Step 7: Forward one port on the router (router admin page)

Forward **UDP 51820** to the gateway's IP (`192.168.2.40`). This is the only port opened for the whole office.

Check that you actually have a public IP: compare the router's WAN IP with `curl ifconfig.me` on the gateway. If they're different, the internet provider is using CGNAT, and port forwarding won't work without asking them for a public IP.

## Step 8: Keep the address up to date with DuckDNS

Most home and small office internet plans change IP address now and then, which would break everyone's VPN. DuckDNS is a free name that always points at the current IP.

1. Sign up at duckdns.org and create a domain, like `yourname.duckdns.org`.
2. On the gateway, run `crontab -e` and add this line to update it every 5 minutes:

```
*/5 * * * * curl -s "https://www.duckdns.org/update?domains=yourname&token=YOUR_DUCKDNS_TOKEN&ip=" >/dev/null
```

The token is a password. Keep it out of Git.

## Step 9: Give each person a config (their laptop or phone)

Start from [`config/client.conf.example`](../config/client.conf.example). The `AllowedIPs` line decides what each person reaches:

| Access level | `AllowedIPs` | Example |
|---|---|---|
| Full office network | `192.168.2.0/24, 10.8.0.0/24` | Owner, IT |
| File server only | `192.168.2.30/32` | Regular staff |
| File server plus one other machine | `192.168.2.30/32, 192.168.2.22/32` | Staff who also need one specific PC |

- **Laptop:** install the WireGuard app, then choose **Add Tunnel** and **Import tunnel(s) from file**.
- **Phone:** make a QR code on the gateway and scan it with the WireGuard app:

```bash
sudo bash -c 'qrencode -t ansiutf8 < /etc/wireguard/clients/staff1-phone.conf'
```

Delete client config files from the gateway once they're imported.

## Step 10: Enforce access on the gateway (recommended)

`AllowedIPs` on the person's device only controls routing, and someone could edit their own copy. To really lock a person to the file server, add a firewall rule on the gateway. For example, to limit `10.8.0.4` to the file server only:

```bash
sudo iptables -I FORWARD -s 10.8.0.4 -j DROP
sudo iptables -I FORWARD -s 10.8.0.4 -d 192.168.2.30 -j ACCEPT
```

To keep rules across reboots, add them to the `PostUp`/`PostDown` lines in `wg0.conf`.

## Testing

Always test from **outside** the network, because testing from inside the office often fails even when everything is set up right.

1. Turn off Wi-Fi on a phone so it's on mobile data.
2. Turn on the WireGuard tunnel.
3. Open the file share, or check the app: **Latest handshake** should say a few seconds or minutes ago.
4. On the gateway, `sudo wg` shows the same handshake for that peer.

## What went wrong when I set this up

The first attempt failed for two reasons, which is why this guide uses Armbian on the eMMC:

1. **A bad microSD card.** The card I started with turned out to be fake or failing, and the system kept corrupting.
2. **An old kernel.** The first image I flashed ran Linux kernel 4.4, which is too old for WireGuard.

The fix was to flash a current Armbian image to a good microSD card, boot from it, and then copy the system onto the board's built-in eMMC with `armbian-install`. The eMMC is soldered on, so there's no card left to fail.
