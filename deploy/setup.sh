#!/usr/bin/env bash
set -euo pipefail

# One-time setup script for gym-journal on a home server.
# Run as root: sudo bash deploy/setup.sh

if [[ $EUID -ne 0 ]]; then
  echo "Error: this script must be run as root (sudo bash deploy/setup.sh)" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "=== Gym Journal Setup ==="
echo "Project directory: $PROJECT_DIR"
echo ""

# Check prerequisites
echo "Checking prerequisites..."

if ! command -v docker &>/dev/null; then
  echo "Error: Docker is not installed. Install it first:" >&2
  echo "  https://docs.docker.com/engine/install/ubuntu/" >&2
  exit 1
fi

if ! docker compose version &>/dev/null; then
  echo "Error: Docker Compose (v2) is not available. Ensure Docker is up to date." >&2
  exit 1
fi

if ! command -v openssl &>/dev/null; then
  echo "Error: openssl is not installed. Run: apt-get install -y openssl" >&2
  exit 1
fi

echo "All prerequisites found."
echo ""

# Prompt for NEXTAUTH_SECRET
DEFAULT_SECRET="$(openssl rand -base64 32)"
read -rp "NEXTAUTH_SECRET [auto-generated, press Enter to accept]: " INPUT_SECRET
NEXTAUTH_SECRET="${INPUT_SECRET:-$DEFAULT_SECRET}"

# Public address. A *.ts.net address also starts the Tailscale Funnel sidecar.
echo "For Tailscale Funnel use https://gym-journal.<your-tailnet>.ts.net (admin console -> DNS shows the tailnet name)."
DEFAULT_URL="http://localhost:3001"
read -rp "NEXTAUTH_URL [default: $DEFAULT_URL]: " INPUT_URL
NEXTAUTH_URL="${INPUT_URL:-$DEFAULT_URL}"
COMPOSE_PROFILES=""
if [[ "$NEXTAUTH_URL" == *.ts.net* ]]; then COMPOSE_PROFILES="ts"; fi

# Prompt for POSTGRES_PASSWORD
DEFAULT_PG_PASS="$(openssl rand -base64 24 | tr -dc 'a-zA-Z0-9' | head -c 32)"
read -rp "POSTGRES_PASSWORD [auto-generated, press Enter to accept]: " INPUT_PG_PASS
POSTGRES_PASSWORD="${INPUT_PG_PASS:-$DEFAULT_PG_PASS}"

# Prompt for ANTHROPIC_API_KEY
echo ""
echo "ANTHROPIC_API_KEY is required for the AI workout name generator."
echo "Get your key at: https://console.anthropic.com/"
read -rp "ANTHROPIC_API_KEY (leave blank to skip): " ANTHROPIC_API_KEY

echo ""

# Write .env file
ENV_FILE="$PROJECT_DIR/.env"
echo "Writing $ENV_FILE ..."
cat > "$ENV_FILE" <<EOF
COMPOSE_PROFILES=${COMPOSE_PROFILES}
NEXTAUTH_SECRET=${NEXTAUTH_SECRET}
NEXTAUTH_URL=${NEXTAUTH_URL}
POSTGRES_PASSWORD=${POSTGRES_PASSWORD}
ANTHROPIC_API_KEY=${ANTHROPIC_API_KEY}
NODE_ENV=production
EOF
chmod 600 "$ENV_FILE"
echo "Wrote $ENV_FILE (mode 600)"
echo ""

# Build Docker image
echo "Building Docker image..."
cd "$PROJECT_DIR"
docker compose build
echo ""

# systemd units default to /opt/gym-journal; rewrite to this repo so compose finds .env and docker-compose.yml
install_unit() {
  local src="$1"
  local dest="$2"
  sed "s#/opt/gym-journal#${PROJECT_DIR}#g" "$src" > "$dest"
  chmod 644 "$dest"
}

# Copy and enable systemd service
SYSTEMD_DIR="/etc/systemd/system"
echo "Installing systemd service (WorkingDirectory=$PROJECT_DIR)..."
install_unit "$SCRIPT_DIR/gym-journal.service" "$SYSTEMD_DIR/gym-journal.service"
install_unit "$SCRIPT_DIR/gym-journal-backup.service" "$SYSTEMD_DIR/gym-journal-backup.service"
cp "$SCRIPT_DIR/gym-journal-backup.timer" "$SYSTEMD_DIR/gym-journal-backup.timer"
chmod 644 "$SYSTEMD_DIR/gym-journal-backup.timer"

install_unit "$SCRIPT_DIR/gym-journal-funnel.service" "$SYSTEMD_DIR/gym-journal-funnel.service"
install_unit "$SCRIPT_DIR/gym-journal-funnel.timer" "$SYSTEMD_DIR/gym-journal-funnel.timer"

systemctl daemon-reload
systemctl enable gym-journal.service
echo "Enabled gym-journal.service"

# Enable backup timer
systemctl enable --now gym-journal-backup.timer
echo "Enabled gym-journal-backup.timer"
echo ""

# Start the app
echo "Starting gym-journal..."
systemctl start gym-journal.service
if [[ "$COMPOSE_PROFILES" == "ts" ]]; then
  systemctl enable --now gym-journal-funnel.timer
  echo "First run: open the login link from 'docker logs gymjournal-tailscale' to add the node to your tailnet."
fi
echo ""

echo "=== Setup complete! ==="
echo ""
echo "Gym Journal is running at: $NEXTAUTH_URL"
echo ""
echo "Useful commands:"
echo "  sudo systemctl status gym-journal"
echo "  sudo systemctl restart gym-journal"
echo "  sudo journalctl -u gym-journal -f"
echo "  sudo bash $SCRIPT_DIR/redeploy.sh"
