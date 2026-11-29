#!/bin/bash
# Flag Survival Arena - one-time VPS setup (Ubuntu 22.04 / 24.04). Run as root.
# Usage:  bash setup.sh  YOUR_GITHUB_NAME/YOUR_REPO
set -e
REPO="$1"
if [ -z "$REPO" ]; then echo "Usage: bash setup.sh YOUR_GITHUB_NAME/YOUR_REPO"; exit 1; fi

echo "==> Installing packages (takes 2-4 minutes)..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y xvfb pulseaudio pulseaudio-utils ffmpeg tmux wget curl \
  fonts-noto-color-emoji fonts-noto-core fonts-dejavu-core

echo "==> Installing Google Chrome..."
wget -q -O /tmp/chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
apt-get install -y /tmp/chrome.deb

echo "==> Creating user 'arena'..."
id arena >/dev/null 2>&1 || useradd -m -s /bin/bash arena
mkdir -p /home/arena/arena

echo "==> Downloading arena files from GitHub ($REPO)..."
curl -fsSL -o /home/arena/arena/index.html "https://raw.githubusercontent.com/$REPO/main/index.html"
curl -fsSL -o /home/arena/arena/stream.sh  "https://raw.githubusercontent.com/$REPO/main/stream.sh"
echo "$REPO" > /home/arena/arena/repo.txt
chmod +x /home/arena/arena/stream.sh
chown -R arena:arena /home/arena/arena

echo ""
echo "✅ Setup done. Next steps:"
echo "   1)  su - arena"
echo "   2)  echo 'PASTE-YOUR-STREAM-KEY' > ~/arena/key.txt"
echo "   3)  tmux new -s arena"
echo "   4)  ~/arena/stream.sh"
