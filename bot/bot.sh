#!/usr/bin/env bash
set -euo pipefail

NS="$(cat /etc/xray/dns 2>/dev/null || true)"
PUB="$(cat /etc/slowdns/server.pub 2>/dev/null || true)"
domain="$(cat /etc/xray/domain 2>/dev/null || true)"

grenbo="\e[92;1m"
NC='\e[0m'

KYT_BASE="/usr/bin/kyt"
VENV_DIR="$KYT_BASE/venv"

echo -e "${grenbo}Installing Dependencies...${NC}"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq python3 python3-pip python3-venv git unzip wget curl

# Bersihkan speedtest lama jika ada (biar tidak bentrok)
apt-get remove -y speedtest-cli >/dev/null 2>&1 || true

mkdir -p /usr/bin
cd /usr/bin
rm -rf bot bot.zip kyt.zip
wget -q "https://raw.githubusercontent.com/Ultramen44/ultra/refs/heads/main/bot/bot.zip"
unzip -qo bot.zip
if [ -d /usr/bin/bot ]; then
  mv /usr/bin/bot/* /usr/bin/
  rm -rf /usr/bin/bot
fi
chmod +x /usr/bin/* 2>/dev/null || true
rm -f /usr/bin/bot.zip

wget -q "https://raw.githubusercontent.com/Ultramen44/ultra/refs/heads/main/bot/kyt.zip"
unzip -qo kyt.zip
rm -f /usr/bin/kyt.zip

mkdir -p "$KYT_BASE"

# --- UPDATE PENTING DISINI: VENV + FALLBACK UBUNTU 20/22/24 ---
install_kyt_deps() {
  local py_bin="/usr/bin/python3"
  if python3 -m venv "$VENV_DIR" >/dev/null 2>&1 && [ -x "$VENV_DIR/bin/python" ]; then
    "$VENV_DIR/bin/python" -m pip install --upgrade -q pip || true
    if [ -f "$KYT_BASE/requirements.txt" ]; then
      "$VENV_DIR/bin/pip" install -q -r "$KYT_BASE/requirements.txt" || true
    fi
    "$VENV_DIR/bin/pip" install -q speedtest-cli requests
    PY_BIN="$VENV_DIR/bin/python"
  else
    local pip_flags=""
    if python3 -m pip install --help 2>/dev/null | grep -q -- "--break-system-packages"; then
      pip_flags="--break-system-packages"
    fi
    python3 -m pip install $pip_flags --upgrade -q pip || true
    if [ -f "$KYT_BASE/requirements.txt" ]; then
      python3 -m pip install $pip_flags -q -r "$KYT_BASE/requirements.txt" || true
    fi
    python3 -m pip install $pip_flags -q speedtest-cli requests
    PY_BIN="$py_bin"
  fi
}

install_kyt_deps
chmod +x "$KYT_BASE/shell/bot/"* 2>/dev/null || true

clear
echo ""
echo -e "\033[1;36m━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\033[0m"
echo -e " \e[1;97;101m          ADD BOT PANEL           \e[0m"
echo -e "\033[1;36m━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\033[0m"
echo -e "${grenbo}Tutorial Creat Bot and ID Telegram${NC}"
echo -e "${grenbo}[*] Creat Bot and Token Bot : @BotFather${NC}"
echo -e "${grenbo}[*] Info Id Telegram : @MissRose_bot , perintah /info${NC}"
echo -e "\033[1;36m━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\033[0m"
read -rp "[*] Input your Bot Token : " bottoken
read -rp "[*] Input Your Id Telegram : " admin

touch "$KYT_BASE/var.txt"
for key in BOT_TOKEN ADMIN DOMAIN PUB HOST; do
  sed -i "/^${key}=/d" "$KYT_BASE/var.txt"
done

{
  echo "BOT_TOKEN=\"${bottoken}\""
  echo "ADMIN=\"${admin}\""
  echo "DOMAIN=\"${domain}\""
  echo "PUB=\"${PUB}\""
  echo "HOST=\"${NS}\""
} >> "$KYT_BASE/var.txt"

clear

cat > /etc/systemd/system/kyt.service << END
[Unit]
Description=Simple kyt - @kyt
After=network.target

[Service]
WorkingDirectory=/usr/bin
Environment=PYTHONUNBUFFERED=1
ExecStart=${PY_BIN} -m kyt
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
END

systemctl daemon-reload
systemctl enable kyt
systemctl restart kyt

cd /root
rm -f /root/bot.sh

echo "Done"
echo "Your Data Bot"
echo -e "==============================="
echo "Token Bot      : $bottoken"
echo "Admin          : $admin"
echo "Domain         : $domain"
echo "Pub            : $PUB"
echo "Host           : $NS"
echo -e "==============================="
echo "Setting done"
sleep 2
clear

echo "Installations complete, type /menu on your bot"


### Catatan Tambahan
* Jika kode di dalam `kyt.zip` memakai `python-telegram-bot` v20+ dan tombolnya masih macet di Ubuntu 24.04, cek apakah handler-nya memakai `allowed_updates=Update.ALL_TYPES` (karena `var.txt` dan `kyt` tidak disertakan di lampiran)[cite: 2].
* Jika `requirements.txt` di dalam `kyt.zip` berisi paket lama yang gagal di-build di Python 3.12 (Ubuntu 24.04), jalankan `journalctl -u kyt.service -n 30 --no-pager` untuk melihat modul mana yang perlu di-pin versinya.
