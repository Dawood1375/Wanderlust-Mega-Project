#!/bin/bash

set -e

file="../frontend/.env.docker"

if [ ! -f "$file" ]; then
    echo "ERROR: Frontend environment file not found."
    exit 1
fi

sed -i 's|^VITE_API_PATH=.*|VITE_API_PATH="http://localhost:31100"|' "$file"

echo "Frontend VITE_API_PATH updated successfully."
