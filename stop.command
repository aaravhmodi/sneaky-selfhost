#!/bin/sh
cd "$(dirname "$0")" && docker compose stop && echo "Sneaky is stopped."
