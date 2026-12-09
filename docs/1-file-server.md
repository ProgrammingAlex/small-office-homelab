# 1. File server (Raspberry Pi 5 + Samba)

The file server holds the shared folders. Windows, Mac and phones can all open Samba (SMB) shares, so staff don't need any special software.

**Everything on this page is done on the file server (Pi 5)** unless it says otherwise.

## Before you start

- Raspberry Pi OS (64-bit) installed, with SSH turned on
- Plugged into the router with an ethernet cable
- A static IP, so the address never changes (this guide uses `192.168.2.30`). The easiest way is a DHCP reservation in the router.

## Step 1: Mount the storage drive

Find the NVMe drive and its UUID:

```bash
lsblk -f
```

Create the mount folder and add the drive to `/etc/fstab` so it mounts at every boot. Replace `YOUR-DRIVE-UUID` with the UUID from `lsblk`:

```bash
sudo mkdir -p /mnt/disk1
echo "UUID=YOUR-DRIVE-UUID /mnt/disk1 ext4 defaults,nofail 0 2" | sudo tee -a /etc/fstab
sudo mount -a
df -h /mnt/disk1
```

`nofail` means the Pi still boots if the drive is ever missing.

## Step 2: Install Samba

```bash
sudo apt update
sudo apt install -y samba
```

## Step 3: Create accounts and groups

Each person gets their own account. Staff accounts are **Samba-only**: they can open shares, but they can't log in to the Pi itself.

```bash
# One Samba-only account per person (repeat for each)
sudo adduser --no-create-home --disabled-login --gecos "" staff1

# Groups for shared folders
sudo groupadd managers
sudo groupadd team
sudo groupadd everyone-staff

# Put people in groups
sudo usermod -aG everyone-staff staff1
sudo usermod -aG team staff1
```

Set each person's **Samba** password. This is separate from any Linux password:

```bash
sudo smbpasswd -a staff1
```

## Step 4: Create the shared folders

```bash
sudo mkdir -p /mnt/disk1/{private,joint,familyFolder,friendsFolder}

sudo chown owner:owner          /mnt/disk1/private
sudo chown owner:managers       /mnt/disk1/joint
sudo chown owner:team           /mnt/disk1/familyFolder
sudo chown owner:everyone-staff /mnt/disk1/friendsFolder

# 2770 = owner and group can read/write, nobody else can see inside,
# and new files keep the folder's group
sudo chmod 2770 /mnt/disk1/joint /mnt/disk1/familyFolder /mnt/disk1/friendsFolder
sudo chmod 0700 /mnt/disk1/private
```

Replace `owner` with your own Linux username.

## Step 5: Configure the shares

Back up the default config, then replace it with [`config/smb.conf.example`](../config/smb.conf.example):

```bash
sudo cp /etc/samba/smb.conf /etc/samba/smb.conf.original
sudo nano /etc/samba/smb.conf
```

The important lines:

- `hosts allow` only lets in the office LAN (`192.168.2.0/24`) and the VPN (`10.8.0.0/24`). Everything else is refused.
- `valid users` on each share is the real lock. Even someone on the network can't open a share they're not listed on.

Check the config for mistakes, then start Samba:

```bash
testparm
sudo systemctl restart smbd nmbd
sudo systemctl enable smbd nmbd
sudo systemctl status smbd --no-pager
```

Look for `active (running)`.

## Step 6: Connect from Windows (on each staff PC)

1. Open File Explorer and right-click **This PC**, then choose **Map network drive**.
2. Pick a letter and enter the share path, for example `\\192.168.2.30\friendsFolder`.
3. Tick **Connect using different credentials** and sign in with that person's Samba username and password.

The drive then shows up under **This PC**. A person only sees the contents of shares they're allowed into. Any other share asks for a password and refuses theirs.

## Testing

- Sign in as a staff account and confirm you **can** open `friendsFolder`.
- With the same account, confirm `private` **refuses** you.
- From outside the office, connect to the VPN first (see [guide 2](2-vpn-gateway.md)), then open the same path.
