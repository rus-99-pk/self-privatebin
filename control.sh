#!/bin/bash

# Exit immediately if a command exits with a non-zero status.
set -ex

# --- Configuration ---
TARGET_USER="privatebin"
TARGET_DIR="${HOME}/servers/${TARGET_USER}"

# --- Linux Environment Setup ---
# This script is designed for Linux systems only.
echo "Linux detected. A dedicated '${TARGET_USER}' user will be created and used."
DOCKER_CMD="docker compose"
OWNER_STRING="${TARGET_USER}:${TARGET_USER}"
SED_INPLACE="sed -i"
# Run Docker commands as the '${TARGET_USER}' user for better security.
DOCKER_RUN_CMD="sudo -u ${TARGET_USER} ${DOCKER_CMD}"


# --- Functions ---

# Function to display help message
show_help() {
    echo "Usage: $0 {deploy|start|stop|restart}"
    echo
    echo "A script to manage the PrivateBin and Caddy dockerized service."
    echo
    echo "Commands:"
    echo "  deploy   - Performs the one-time setup and initial launch of the service."
    echo "  start    - Starts the services in detached mode."
    echo "  stop     - Stops and removes the service containers."
    echo "  restart  - Restarts the services."
    echo
}

# Deployment function
deploy() {
    echo "Starting deployment to ${TARGET_DIR}..."

    # 1. Create user and group
    if id "${TARGET_USER}" &>/dev/null; then
        echo "User '${TARGET_USER}' already exists. Skipping creation."
    else
        echo "Creating system user '${TARGET_USER}'..."
        sudo useradd --system --shell /bin/false --home-dir "${TARGET_DIR}" ${TARGET_USER}
        echo "User '${TARGET_USER}' created."
    fi
    if getent group docker >/dev/null; then
        echo "Adding user '${TARGET_USER}' to the 'docker' group..."
        sudo usermod -aG docker ${TARGET_USER}
    fi

    # Set UID/GID for .env file
    DEPLOY_UID=$(id -u ${TARGET_USER})
    DEPLOY_GID=$(id -g ${TARGET_USER})
    
    # 2. Create directory and move files
    echo "Setting up directory structure in ${TARGET_DIR}..."
    sudo mkdir -p "${TARGET_DIR}"
    sudo cp ./docker-compose.yaml "${TARGET_DIR}/"
    sudo cp ./Caddyfile "${TARGET_DIR}/"

    # 3. Create .env file with appropriate UID/GID
    echo "Creating .env file..."
    {
        echo "UID=${DEPLOY_UID}"
        echo "GID=${DEPLOY_GID}"
    } | sudo tee "${TARGET_DIR}/.env" > /dev/null
    echo ".env file created with UID=${DEPLOY_UID}, GID=${DEPLOY_GID}."

    # 4. Prompt for Basic Auth credentials
    read -p "Enter username for Basic Auth: " username
    read -sp "Enter password for Basic Auth: " password
    echo

    # 5. Hash the password using the Caddy container (robust method)
    echo "Hashing password..."
    echo "Pulling latest caddy:2 image to ensure compatibility..."
    docker pull caddy:2
    
    # Securely pass the password via stdin to avoid it showing up in the process list.
    hashed_password=$(echo "$password" | docker run --rm -i caddy:2 caddy hash-password)
    echo "Password successfully hashed."

    # 6. Replace placeholders in Caddyfile
    echo "Updating Caddyfile with credentials..."
    temp_caddyfile=$(mktemp)
    cp "${TARGET_DIR}/Caddyfile" "$temp_caddyfile"
    $SED_INPLACE "s|<username>|${username}|g" "$temp_caddyfile"
    # Use a different delimiter (#) for the password hash, as it can contain slashes.
    $SED_INPLACE "s#<password>#${hashed_password}#g" "$temp_caddyfile"
    sudo mv "$temp_caddyfile" "${TARGET_DIR}/Caddyfile"
    echo "Caddyfile updated."
    
    # 7. Set correct ownership and permissions
    echo "Setting file permissions..."
    sudo chown -R ${OWNER_STRING} "${TARGET_DIR}"
    sudo chmod -R 750 "${TARGET_DIR}"

    # 8. Start the services
    echo "Starting services via Docker Compose..."
    cd "${TARGET_DIR}"
    # DOCKER_RUN_CMD is set at the top of the script
    $DOCKER_RUN_CMD up -d

    echo "✅ Deployment completed successfully!"
}

# --- Main Script Logic ---
if [ $# -eq 0 ]; then
    show_help
    exit 1
fi

case "$1" in
    deploy)
        deploy
        ;;
    start)
        echo "Starting services..."
        cd "${TARGET_DIR}" && ($DOCKER_RUN_CMD up -d)
        echo "Services started."
        ;;
    stop)
        echo "Stopping services..."
        cd "${TARGET_DIR}" && ($DOCKER_RUN_CMD down)
        echo "Services stopped."
        ;;
    restart)
        echo "Restarting services..."
        cd "${TARGET_DIR}" && ($DOCKER_RUN_CMD restart)
        echo "Services restarted."
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        echo "Error: Unknown command '$1'"
        echo
        show_help
        exit 1
        ;;
esac

exit 0