#!/bin/sh
echo "starting the notes API"
gunicorn --bind 0.0.0.0:8000 --workers 1 --threads 4 app:app
