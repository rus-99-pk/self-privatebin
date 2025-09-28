# Self-PrivateBin Deployment Manager

This project provides a turnkey solution for quickly deploying a secure instance of **PrivateBin** using **Docker** and the **Caddy** web server. The `control.sh` script fully automates the installation, configuration, and management process.

## Tech Stack

![Docker](https://img.shields.io/badge/Docker-2496ED?style=for-the-badge&logo=docker&logoColor=white)![Caddy](https://img.shields.io/badge/Caddy-005182?style=for-the-badge&logo=caddy&logoColor=white)![PrivateBin](https://img.shields.io/badge/-PrivateBin-1a9143?style=for-the-badge)![NGINX](https://img.shields.io/badge/NGINX-009639?style=for-the-badge&logo=nginx&logoColor=white)![GNU Bash](https://img.shields.io/badge/GNU%20Bash-4EAA25?style=for-the-badge&logo=GNU%20Bash&logoColor=white)![Alpine Linux](https://img.shields.io/badge/Alpine_Linux-0D597F?style=for-the-badge&logo=alpine-linux&logoColor=white)

## Features

-   **Full Automation**: The `control.sh` script handles all the routine installation and setup tasks.
-   **Security by Default**:
    -   The service runs under a dedicated system user with limited privileges.
    -   Automatic generation and management of HTTPS certificates from Let's Encrypt, thanks to Caddy.
    -   Access to the service is protected by basic authentication (username and password).
-   **Containerization**: All components are isolated in Docker containers, ensuring a clean system and easy management.
-   **Minimalism**: Uses lightweight images (`alpine`) to reduce resource consumption.

## Prerequisites

Before you begin, ensure that the following are installed on your server (Ubuntu/Debian recommended):

1.  **Docker**
2.  **Docker Compose**

Additionally, the user running the script must have permission to execute commands with `sudo`.

## File Structure

```
.
├── Caddyfile             # Configuration for the Caddy web server
├── docker-compose.yaml   # Service definitions for Docker Compose
├── control.sh            # Script for managing the deployment
└── README.md             # This file
```

## Installation and Usage

### 1. Preparation

Clone the repository or simply download all the files (`Caddyfile`, `docker-compose.yaml`, `control.sh`) into a single directory on your server.

### 2. Make the script executable

```bash
chmod +x control.sh
```

### 3. Deploy

Run the `deploy` command. This is the initial setup and only needs to be performed once.

```bash
sudo ./control.sh deploy
```

The script will perform the following actions:
-   Create the `privatebin` system user to isolate the service.
-   Move all necessary files to `/opt/privatebin`.
-   Prompt you for a **username** and **password** for accessing PrivateBin.
-   Automatically hash the password and insert the credentials into the `Caddyfile`.
-   Set the correct file permissions.
-   Start the Docker containers in the background.

### 4. Service Management

After deployment, you can manage the service with the following commands:

-   **Start the services:**
    ```bash
    sudo ./control.sh start
    ```

-   **Stop and remove the containers:**
    ```bash
    sudo ./control.sh stop
    ```

-   **Restart the services:**
    ```bash
    sudo ./control.sh restart
    ```

-   **Show help:**
    ```bash
    ./control.sh help
    ```

## Accessing the Service

After a successful deployment, the service will be available at your server's address.

1.  Open `https://<your_domain_or_IP>` in your browser.
2.  On the first visit, Caddy will automatically issue and install an HTTPS certificate (thanks to the `on_demand_tls` option).
3.  The browser will prompt you for the username and password you specified during the deployment step.
4.  After successful authentication, you will see the PrivateBin interface.

## Configuration

-   **`docker-compose.yaml`**: Defines two services: `privatebin` (the application itself) and `caddy` (the web server). All data is stored in Docker volumes for persistence.
-   **`Caddyfile`**: Configures Caddy as a reverse proxy for PrivateBin, enabling automatic HTTPS and basic authentication. The `<username>` and `<password>` placeholders are replaced by the `control.sh` script during deployment.