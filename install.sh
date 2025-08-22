#!/usr/bin/env bash
set -euo pipefail

# --- Helper ---
log() { echo -e "\033[1;32m[+]\033[0m $*"; }
warn() { echo -e "\033[1;33m[!]\033[0m $*"; }
err() { echo -e "\033[1;31m[x]\033[0m $*" >&2; }

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TARGET_USER="${USER}"
HOME_DIR="${HOME}"
SSH_DIR="${HOME_DIR}/.ssh"

# --- Dateien kopieren (User-Kontext) ---
if [[ -f "${SCRIPT_DIR}/.gitconfig" ]]; then
  log "Kopiere .gitconfig nach ${HOME_DIR}/.gitconfig"
  cp -f "${SCRIPT_DIR}/.gitconfig" "${HOME_DIR}/.gitconfig"
fi

mkdir -p "$SSH_DIR"
chmod 700 "$SSH_DIR"

if [[ -f "${SCRIPT_DIR}/authorized_keys" ]]; then
  log "Kopiere authorized_keys nach ${SSH_DIR}/authorized_keys"
  cp -f "${SCRIPT_DIR}/authorized_keys" "${SSH_DIR}/authorized_keys"
  chmod 600 "${SSH_DIR}/authorized_keys"
fi

# --- SSH-Key erzeugen falls nötig ---
KEYFILE="${SSH_DIR}/id_ed25519"
if [[ ! -f "$KEYFILE" ]]; then
  log "Erzeuge neues SSH-Keypair (ed25519)…"
  ssh-keygen -t ed25519 -C "$(hostname)" -f "$KEYFILE" -N ""
  chmod 600 "$KEYFILE"
  chmod 644 "${KEYFILE}.pub"
else
  log "SSH-Keypair ${KEYFILE} existiert bereits – überspringe."
fi

# --- System-Update ---
log "Führe System-Update durch (sudo nötig)…"
sudo apt-get update -y
sudo DEBIAN_FRONTEND=noninteractive apt-get -y full-upgrade
sudo apt-get -y autoremove --purge
sudo apt-get -y clean

# --- Docker installieren ---
log "Installiere Docker & Compose (sudo nötig)…"
sudo apt-get -y install ca-certificates curl gnupg lsb-release

curl -fsSL test.docker.com -o get-docker.sh && sh get-docker.sh

sudo apt-get update -y
sudo apt-get -y install \
  docker-ce docker-ce-cli containerd.io \
  docker-buildx-plugin docker-compose-plugin

# --- Docker-Gruppe & Service ---
log "Füge ${TARGET_USER} zur docker-Gruppe hinzu (sudo nötig)…"
sudo groupadd -f docker
sudo usermod -aG docker "$TARGET_USER"

log "Aktiviere & starte Docker (sudo nötig)…"
sudo systemctl enable --now docker

# --- Fertig ---
log "Setup abgeschlossen."
echo "Bitte rebooten."
