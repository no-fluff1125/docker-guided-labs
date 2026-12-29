#!/usr/bin/env bash
# The migration job. It runs once after every deployment and adds a column to the notes table.
cd "$(dirname "$0")" || exit 1
docker run --rm --network labfinal_default --env-file app.env labfinal-api python migrate.py
