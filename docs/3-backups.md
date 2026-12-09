# 3. Nightly backups

Besides WireGuard, the gateway runs a **ZeroTier network controller**. It's a second, self-hosted VPN network for people who only need to reach a few shared machines. The controller's identity lives in `/var/lib/zerotier-one`. If that folder is lost, the network ID changes and **every device has to rejoin from scratch**. So it's copied to the file server every night.

**Each step says which machine it's on.**

## Step 1: Make the backup folder (file server, Pi 5)

It goes in the `private` share so only the owner can see it:

```bash
mkdir -p /mnt/disk1/private/backups/rockpi-zerotier
```

## Step 2: Give the gateway a key for the file server (VPN gateway, Rock Pi)

This lets the backup copy files over SSH without a password. Replace `FILESERVER_USER` with your username on the file server:

```bash
sudo ssh-keygen -t ed25519 -f /root/.ssh/zt_backup -N ""
sudo ssh-copy-id -i /root/.ssh/zt_backup.pub FILESERVER_USER@192.168.2.30
```

## Step 3: Install the script (VPN gateway, Rock Pi)

Copy [`scripts/zt-backup.sh`](../scripts/zt-backup.sh) to `/usr/local/bin/zt-backup.sh`, change `FILESERVER_USER`, then make it executable and run it once:

```bash
sudo nano /usr/local/bin/zt-backup.sh
sudo chmod +x /usr/local/bin/zt-backup.sh
sudo /usr/local/bin/zt-backup.sh
```

A line ending in `100%` means the file copied over.

## Step 4: Schedule it (VPN gateway, Rock Pi)

```bash
sudo crontab -e
```

Add this line at the bottom to run it every night at 3:30 AM:

```
30 3 * * * /usr/local/bin/zt-backup.sh
```

Check that it saved:

```bash
sudo crontab -l
```

## Checking it works

On a Windows PC with the `private` share mapped (as `P:` here):

```
dir P:\backups\rockpi-zerotier
```

Or on the **file server**:

```bash
ls -la /mnt/disk1/private/backups/rockpi-zerotier
```

You should see one `zt-backup-YYYY-MM-DD.tar.gz` per night, all timestamped 03:30 AM, and nothing older than 30 days. Each backup is only about 4 KB.

## Restoring

If the gateway ever has to be rebuilt, install ZeroTier and ZeroUI again, then put the latest backup back in place:

```bash
sudo systemctl stop zerotier-one
sudo tar xzf zt-backup-YYYY-MM-DD.tar.gz -C /
sudo systemctl start zerotier-one
```

Everyone stays on the same network without rejoining.
