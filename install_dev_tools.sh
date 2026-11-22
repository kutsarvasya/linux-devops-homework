
#!/usr/bin/env bash

set -e

echo "Installing DevOps tools"

# Update package lists
sudo apt-get update

# Install Docker if missing
if command -v docker >/dev/null 2>&1; then
    echo "Docker is already installed"
else
    echo "Installing Docker..."
    sudo apt-get install -y docker.io
fi

# Install Docker Compose if missing
if docker compose version >/dev/null 2>&1; then
    echo "Docker Compose is already installed"
else
    echo "Installing Docker Compose..."
    sudo apt-get install -y docker-compose-v2
fi

# Check Python version (3.9+ required)
if command -v python3 >/dev/null 2>&1 && \
   python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))'; then
    echo "Python $(python3 --version) is already installed"
else
    echo "Installing Python..."
    sudo apt-get install -y python3
fi

# Install pip and venv if missing
if ! python3 -m pip --version >/dev/null 2>&1; then
    sudo apt-get install -y python3-pip
fi

if ! python3 -m venv --help >/dev/null 2>&1; then
    sudo apt-get install -y python3-venv
fi

# Install Django in a virtual environment
VENV_DIR="$HOME/.venvs/devops-django"

if [ -x "$VENV_DIR/bin/python" ] && \
   "$VENV_DIR/bin/python" -m django --version >/dev/null 2>&1; then
    echo "Django is already installed"
else
    echo "Installing Django..."
    sudo apt-get install -y python3-venv
    python3 -m venv "$VENV_DIR"
    "$VENV_DIR/bin/python" -m pip install Django
fi

echo "Installation completed"
