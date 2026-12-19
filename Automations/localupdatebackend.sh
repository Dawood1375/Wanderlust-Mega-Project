#!/bin/bash

set -e

file="../backend/.env.docker"

if [ ! -f "$file" ]; then
    echo "ERROR: Backend environment file not found."
    exit 1
fi

sed -i 's|^FRONTEND_URL=.*|FRONTEND_URL="http://localhost:5173"|' "$file"

echo "Backend FRONTEND_URL updated successfully."
