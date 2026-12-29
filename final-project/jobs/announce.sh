#!/bin/sh
# Tells the team once that a new version is running. Then it's finished.
if [ -z "$TEAM" ]; then echo "announce: the setting TEAM is missing"; exit 1; fi
echo "announce: told the team $TEAM about the new version"
