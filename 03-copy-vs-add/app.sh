#!/bin/sh
# Checks last night's backup with the restore tool.
status=0
if [ -f /backups/backup.tar.gz ]; then
  echo "backup found"
else
  echo "ERROR: /backups/backup.tar.gz is missing"; status=1
fi
if [ -x /tools/restore.sh ]; then
  /tools/restore.sh /backups/backup.tar.gz || status=1
else
  echo "ERROR: /tools/restore.sh is missing"; status=1
fi
exit $status
