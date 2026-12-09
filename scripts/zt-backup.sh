#!/bin/bash
# Nightly backup of the VPN gateway's ZeroTier controller to the file server.
# Runs on the VPN gateway (Rock Pi) from root's crontab at 03:30:
#   30 3 * * * /usr/local/bin/zt-backup.sh
#
# Replace FILESERVER_USER with your username on the file server.
# The SSH key at /root/.ssh/zt_backup is made once with ssh-keygen (see docs/3-backups.md).

set -e

STAMP=$(date +%F)
TMP=/tmp/zt-backup-$STAMP.tar.gz
SERVER=FILESERVER_USER@192.168.2.30
DEST=/mnt/disk1/private/backups/rockpi-zerotier
KEY=/root/.ssh/zt_backup

# Pack up the controller identity and network list, plus the web UI's data
tar czf "$TMP" -C / var/lib/zerotier-one srv/zero-ui/data

# Copy it to the file server
scp -i "$KEY" "$TMP" "$SERVER:$DEST/"

# Delete backups older than 30 days on the file server
ssh -i "$KEY" "$SERVER" "find $DEST -name '*.tar.gz' -mtime +30 -delete"

rm -f "$TMP"
