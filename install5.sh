#!/bin/bash
# ==================================================
# SCRIPT INSTALL4 - MANUAL EDITION (OS UBUNTU)
# ==================================================

clear
echo -e "\e[32m=== PENGATURAN KREDENSIAL MANUAL ===\e[0m"

# Checking System & Get Version Terpusat (Os Ubuntu)
source /etc/os-release
export OS_ID=$ID
export OS_VERSION=$(echo $VERSION_ID | cut -d '.' -f 1)

# Log khusus downgrade (tampil di layar + tersimpan ke file)
export DOWNGRADE_LOG="/var/log/install3-downgrade.log"
mkdir -p /var/log
touch "$DOWNGRADE_LOG"

# Warna Output Terminal
Green="\e[92;1m"
RED="\e[31m"
YELLOW="\e[33m"
BLUE="\e[36m"
FONT="\e[0m"
GREENBG="\e[42;37m"
REDBG="\e[41;37m"
OK="${Green}--->${FONT}"
ERROR="${RED}[ERROR]${FONT}"
GRAY="\e[1;30m"
NC='\e[0m'
red='\e[1;31m'
green='\e[0;32m'
purple="\e[0;33m"

BANNER_FILE="/etc/kyt.txt"
BANNER_URL="https://raw.githubusercontent.com/Ultramen44/ultra/refs/heads/main/files/issue.net"

function dg_ts() { date "+%Y-%m-%d %H:%M:%S"; }
function dg_log() {
    local level="$1"
    local msg="$2"
    local color="$BLUE"
    case "$level" in
        INFO) color="$YELLOW" ;;
        OK)   color="$green" ;;
        WARN) color="$purple" ;;
        FAIL) color="$red" ;;
    esac
    echo -e "${color}[DOWNGRADE][${level}] ${msg}${NC}"
    echo "[$(dg_ts)] [${level}] ${msg}" >> "$DOWNGRADE_LOG"
}

export IP=$( curl -sS icanhazip.com )
ipsaya=$(curl -sS ipv4.icanhazip.com)
data_server=$(curl -v --insecure --silent https://google.com/ 2>&1 | grep Date | sed -e 's/< Date: //')
date_list=$(date +"%Y-%m-%d" -d "$data_server")

# Input Data Interaktif (Manual)
echo -e "\e[33mSilakan masukkan data konfigurasi awal VPS Anda:\e[0m"
read -p "Masukkan NS Domain (Opsional/Enter jika tidak ada) : " AUTO_NS
read -p "Masukkan Password Email SMTP (App Password Google) : " AUTO_SMTP_PASS

export SMTP_PASS="$AUTO_SMTP_PASS"
export AUTO_NS="$AUTO_NS"

# Banner Standard
echo -e "${YELLOW}----------------------------------------------------------${NC}"
echo -e " WELCOME TO WONG NDEZO SCRIPT PREMIUM ${YELLOW}(${NC}${green} Ubuntu-OS Edition${NC}${YELLOW})${NC}"
echo -e " PROSES PENGECEKAN IP ADDRESS ANDA !!"
echo -e "${purple}----------------------------------------------------------${NC}"
echo -e " ›✅AUTHOR : ${green}WONG NDEZO SCRIPT® ${NC}${YELLOW}(${NC}${green}V 3.5${NC}${YELLOW})${NC}"
echo -e " ›✅DEVELOPER: WONG NDEZO STORE ${YELLOW}(${NC} 2026 ${YELLOW})${NC}"
echo -e "${YELLOW}----------------------------------------------------------${NC}"
echo ""

# Checking Os Architecture
if [[ $( uname -m | awk '{print $1}' ) == "x86_64" ]]; then
    echo -e "${OK} Your Architecture Is Supported ( ${green}$( uname -m )${NC} )"
else
    echo -e "${ERROR} Your Architecture Is Not Supported ( ${YELLOW}$( uname -m )${NC} )"
    exit 1
fi

# Checking System
if [[ "$OS_ID" == "ubuntu" || "$OS_ID" == "debian" ]]; then
    echo -e "${OK} Your OS Is Supported ( ${green}${PRETTY_NAME}${NC} )"
else
    echo -e "${ERROR} Your OS Is Not Supported ( ${YELLOW}${PRETTY_NAME}${NC} )"
    exit 1
fi

if [[ $IP == "" ]]; then
    echo -e "${ERROR} IP Address ( ${YELLOW}Not Detected${NC} )"
else
    echo -e "${OK} IP Address ( ${green}$IP${NC} )"
fi

# Validasi Akses IP Manual
MYIP=$(curl -sS ipv4.icanhazip.com)
izinsc="https://raw.githubusercontent.com/Ultramen44/permision/main/ultra"

rm -f /usr/bin/user /usr/bin/e

DATA_IZIN=$(curl -sL -H "Cache-Control: no-cache" "$izinsc" 2>/dev/null)
CEK_IP=$(echo "$DATA_IZIN" | grep -w "$MYIP")

if [[ -z "$CEK_IP" ]]; then
    echo -e "\e[1;31m[ERROR] AKSES DITOLAK!\e[0m"
    echo -e "\e[1;33mIP VPS Anda ($MYIP) belum terdaftar di WONG NDEZO.\e[0m"
    exit 1
fi

username=$(echo "$CEK_IP" | awk '{print $2}')
echo "$username" >/usr/bin/user

expx=$(echo "$CEK_IP" | awk '{print $3}')
echo "$expx" >/usr/bin/e

if [ "${EUID}" -ne 0 ]; then
    echo "You need to run this script as root"
    exit 1
fi
if [ "$(systemd-detect-virt)" == "openvz" ]; then
    echo "OpenVZ is not supported"
    exit 1
fi

export DEBIAN_FRONTEND=noninteractive
apt-get update -yq >/dev/null 2>&1
apt-get install -yq ruby chrony wondershaper >/dev/null 2>&1
gem install lolcat >/dev/null 2>&1

REPO="https://raw.githubusercontent.com/Ultramen44/ultra/refs/heads/main/"
start=$(date +%s)

function print_ok() { echo -e "${OK} ${BLUE} $1 ${FONT}"; }
function print_install() {
    echo -e "${green} =============================== ${FONT}"
    echo -e "${YELLOW} # $1 ${FONT}"
    echo -e "${green} =============================== ${FONT}"
}
function print_error() { echo -e "${ERROR} ${REDBG} $1 ${FONT}"; }
function print_success() {
    if [[ 0 -eq $? ]]; then
        echo -e "${green} =============================== ${FONT}"
        echo -e "${Green} # $1 berhasil dipasang"
        echo -e "${green} =============================== ${FONT}"
    fi
}

function update_progress() {
    echo -e "${YELLOW}[PROGRESS $1%] $2${NC}"
    echo "[$(dg_ts)] [PROGRESS $1%] $2" >> "$DOWNGRADE_LOG"
}

function ensure_geodata() {
    mkdir -p /usr/local/share/xray /usr/local/bin
    if [[ ! -s /usr/local/share/xray/geoip.dat ]]; then
        curl -fsSL -o /usr/local/share/xray/geoip.dat "https://github.com/Loyalsoldier/v2ray-rules-dat/releases/latest/download/geoip.dat" >/dev/null 2>&1 || true
    fi
    if [[ ! -s /usr/local/share/xray/geosite.dat ]]; then
        curl -fsSL -o /usr/local/share/xray/geosite.dat "https://github.com/Loyalsoldier/v2ray-rules-dat/releases/latest/download/geosite.dat" >/dev/null 2>&1 || true
    fi
    [[ -s /usr/local/share/xray/geoip.dat ]] && cp -f /usr/local/share/xray/geoip.dat /usr/local/bin/geoip.dat
    [[ -s /usr/local/share/xray/geosite.dat ]] && cp -f /usr/local/share/xray/geosite.dat /usr/local/bin/geosite.dat
}

function ensure_ssl_cert() {
    local domain_name
    domain_name=$(cat /etc/xray/domain 2>/dev/null || cat /root/domain 2>/dev/null || echo "localhost")
    [[ -z "$domain_name" ]] && domain_name="localhost"
    mkdir -p /etc/xray /etc/haproxy
    if [[ ! -s /etc/xray/xray.crt || ! -s /etc/xray/xray.key ]]; then
        openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
            -keyout /etc/xray/xray.key -out /etc/xray/xray.crt \
            -subj "/CN=${domain_name}" >/dev/null 2>&1
    fi
    chmod 644 /etc/xray/xray.crt >/dev/null 2>&1
    chmod 600 /etc/xray/xray.key >/dev/null 2>&1
    cat /etc/xray/xray.crt /etc/xray/xray.key > /etc/haproxy/hap.pem
    chmod 600 /etc/haproxy/hap.pem >/dev/null 2>&1
}

function ensure_banner_file() {
    mkdir -p /usr/local/ddos
    if [[ ! -s "$BANNER_FILE" ]]; then
        wget -q -O "$BANNER_FILE" "$BANNER_URL" || true
    fi
    if [[ ! -s "$BANNER_FILE" ]]; then
        cat <<'EOF' > "$BANNER_FILE"
<p style="text-align:center"><b>
<br><font color='green'><b>┏━━━━━━━━━━ ✫ ━━━━━━━━━━┓</b></font>
<br><font color='yellow'><b>✫ WONG NDEZO OFFICIAL ✫</b></font>
<br><font color='green'><b>┗━━━━━━━━━━━━━━━━━━━━━━┛</b></font>
</b></p>
EOF
    fi
    chown root:root "$BANNER_FILE" >/dev/null 2>&1 || true
    chmod 644 "$BANNER_FILE" >/dev/null 2>&1 || true
}

function apply_openssh_banner() {
    local sshd_cfg="/etc/ssh/sshd_config"
    [[ -f "$sshd_cfg" ]] || return 0

    sed -i '/^[[:space:]]*Banner[[:space:]]\+/d' "$sshd_cfg" >/dev/null 2>&1 || true
    sed -i "1i Banner ${BANNER_FILE}" "$sshd_cfg" >/dev/null 2>&1 || true

    if [[ -d /etc/ssh/sshd_config.d ]]; then
        for f in /etc/ssh/sshd_config.d/*.conf; do
            [[ -e "$f" ]] || continue
            if grep -qE '^[[:space:]]*Banner[[:space:]]+none' "$f"; then
                sed -i 's/^[[:space:]]*Banner[[:space:]]\+none/# Banner none (disabled by install4.sh)/' "$f" >/dev/null 2>&1 || true
            fi
        done
    fi

    if sshd -t >/dev/null 2>&1; then
        systemctl daemon-reload >/dev/null 2>&1 || true
        if systemctl is-active --quiet ssh.socket 2>/dev/null; then
            systemctl restart ssh.socket ssh >/dev/null 2>&1 || true
        else
            systemctl restart ssh >/dev/null 2>&1 || true
        fi
    fi
}

function apply_dropbear_banner() {
    local db_cfg="/etc/default/dropbear"
    [[ -f "$db_cfg" ]] || return 0

    python3 - "$db_cfg" "$BANNER_FILE" <<'PY'
import sys

path, banner = sys.argv[1], sys.argv[2]
with open(path, "r", encoding="utf-8", errors="ignore") as f:
    lines = f.readlines()

has_banner = False
has_extra = False
out = []

for line in lines:
    stripped = line.lstrip()
    if stripped.startswith("DROPBEAR_BANNER="):
        out.append(f'DROPBEAR_BANNER="{banner}"\n')
        has_banner = True
    elif stripped.startswith("DROPBEAR_EXTRA_ARGS="):
        val = line.strip().split("=", 1)[1].strip()
        if len(val) >= 2 and ((val.startswith('"') and val.endswith('"')) or (val.startswith("'") and val.endswith("'"))):
            inner = val[1:-1]
        else:
            inner = val
        if "-b " not in inner:
            inner = (inner + f" -b {banner}").strip()
        out.append(f'DROPBEAR_EXTRA_ARGS="{inner}"\n')
        has_extra = True
    else:
        out.append(line)

if not has_banner:
    out.append(f'DROPBEAR_BANNER="{banner}"\n')
if not has_extra:
    out.append(f'DROPBEAR_EXTRA_ARGS="-p 109 -b {banner}"\n')

with open(path, "w", encoding="utf-8") as f:
    f.writelines(out)
PY

    systemctl daemon-reload >/dev/null 2>&1 || true
    if systemctl list-unit-files 2>/dev/null | grep -q '^dropbear\.service'; then
        systemctl restart dropbear >/dev/null 2>&1 || true
    fi
}

function apply_banner() {
    ensure_banner_file
    apply_openssh_banner
    apply_dropbear_banner
}

function make_folder_xray() {
    print_install "Membuat direktori xray"
    mkdir -p /etc/xray /usr/local/share/xray /usr/local/bin /etc/haproxy
    curl -s ifconfig.me > /etc/xray/ipvps
    touch /etc/xray/domain
    mkdir -p /var/log/xray
    chown -R www-data:www-data /var/log/xray >/dev/null 2>&1
    chmod +x /var/log/xray >/dev/null 2>&1
    chmod 755 /var/log/xray >/dev/null 2>&1
    touch /var/log/xray/access.log /var/log/xray/error.log
    chmod 644 /var/log/xray/*.log >/dev/null 2>&1
    mkdir -p /var/lib/kyt >/dev/null 2>&1

    rm -rf /etc/vmess/.vmess.db /etc/vless/.vless.db /etc/trojan/.trojan.db /etc/shadowsocks/.shadowsocks.db /etc/ssh/.ssh.db /etc/bot/.bot.db /etc/user-create/user.log >/dev/null 2>&1
    mkdir -p /etc/bot /etc/vmess /etc/vless /etc/trojan /etc/shadowsocks /etc/ssh /usr/bin/xray/ /var/www/html
    mkdir -p /etc/kyt/limit/{vmess,vless,trojan,ssh}/ip /etc/limit/{vmess,vless,trojan,ssh} /etc/user-create
    touch /etc/vmess/.vmess.db /etc/vless/.vless.db /etc/trojan/.trojan.db /etc/shadowsocks/.shadowsocks.db /etc/ssh/.ssh.db /etc/bot/.bot.db
    echo "& plughin Account" | tee -a /etc/vmess/.vmess.db /etc/vless/.vless.db /etc/trojan/.trojan.db /etc/shadowsocks/.shadowsocks.db /etc/ssh/.ssh.db >/dev/null
    echo "echo -e 'Vps Config User Account'" >> /etc/user-create/user.log
}

function first_setup(){
    timedatectl set-timezone Asia/Jakarta >/dev/null 2>&1
    echo iptables-persistent iptables-persistent/autosave_v4 boolean true | debconf-set-selections
    echo iptables-persistent iptables-persistent/autosave_v6 boolean true | debconf-set-selections
    print_install "Setup Dependencies & Install HAProxy"
    echo -ne " ${YELLOW}Proses instalasi HAProxy berjalan...${NC} "
    apt-get update -yq >/dev/null 2>&1
    apt-get install -yq --no-install-recommends software-properties-common curl gnupg2 lsb-release ca-certificates >/dev/null 2>&1
    apt-get install -yq -o Dpkg::Options::="--force-confold" haproxy >/dev/null 2>&1
    systemctl daemon-reload >/dev/null 2>&1
    systemctl enable haproxy >/dev/null 2>&1
    systemctl restart haproxy >/dev/null 2>&1
    echo -e "${green}[OK]${NC}"
    print_success "HAProxy Installed"
}

function nginx_install() {
    print_install "Setup nginx"
    echo -ne " ${YELLOW}Memasang Nginx Webserver...${NC} "
    apt-get -yq install nginx >/dev/null 2>&1
    echo -e "${green}[OK]${NC}"
}

function base_package() {
    print_install "Menginstall Packet Yang Dibutuhkan (OS Optimized)"
    echo -ne " ${YELLOW}Mengunduh paket massal...${NC} "
    apt-get update -yq >/dev/null 2>&1
    
    local PACKAGES=(
        zip pwgen openssl netcat-openbsd socat cron bash-completion figlet ruby sudo chrony
        speedtest-cli vnstat libnss3-dev libnspr4-dev pkg-config libpam0g-dev libcap-ng-dev 
        libcap-ng-utils libselinux1-dev libcurl4-openssl-dev flex bison make libnss3-tools 
        libevent-dev bc rsyslog dos2unix zlib1g-dev libssl-dev libsqlite3-dev sed dirmngr 
        libxml-parser-perl build-essential gcc g++ python3 python3-pip htop lsof tar wget 
        curl unzip p7zip-full libc6 util-linux msmtp-mta ca-certificates bsd-mailx 
        iptables iptables-persistent netfilter-persistent net-tools gnupg gnupg2 lsb-release 
        shc cmake git screen xz-utils apt-transport-https dnsutils jq openvpn easy-rsa
    )

    DEBIAN_FRONTEND=noninteractive apt-get install -yq --no-install-recommends --ignore-missing "${PACKAGES[@]}" >/dev/null 2>&1
    
    systemctl enable chrony >/dev/null 2>&1
    systemctl restart chrony >/dev/null 2>&1
    chronyc makestep >/dev/null 2>&1
    
    gem install lolcat >/dev/null 2>&1
    apt-get clean all >/dev/null 2>&1
    apt-get autoremove -yq >/dev/null 2>&1
    apt-get remove --purge exim4 ufw firewalld -yq >/dev/null 2>&1
    
    mkdir -p /etc/iptables
    touch /etc/iptables/rules.v4 /etc/iptables/rules.v6
    
    echo -e "${green}[OK]${NC}"
    print_success "Packet Yang Dibutuhkan"
}

function pasang_domain() {
    echo -e ""
    clear
    echo -e "   .----------------------------------."
    echo -e "   |\e[1;32m      PILIH DOMAIN SILAHKAN       \e[0m|"
    echo -e "   '----------------------------------'"
    echo -e "     \e[1;32m1)\e[0m Menggunakan Domain Sendiri"
    echo -e "     \e[1;32m2)\e[0m Menggunakan Domain Script (Point Otomatis)"
    echo -e "   ------------------------------------"
    read -p "   Please select numbers 1-2 or Any Button(Random) : " host
    echo ""
    
    if [[ $host == "1" ]]; then
        echo -e "   \e[1;32mPlease Enter Your Subdomain $NC"
        read -p "   Subdomain: " host1
        mkdir -p /var/lib/kyt /etc/xray
        echo "IP=" >> /var/lib/kyt/ipvps.conf
        echo "$host1" > /etc/xray/domain
        echo "$host1" > /root/domain
        echo ""
    elif [[ $host == "2" ]]; then
        wget -q -O /root/cf.sh ${REPO}files/cf.sh && chmod +x /root/cf.sh && bash /root/cf.sh
        rm -f /root/cf.sh
        clear
    else
        print_install "Random Subdomain/Domain is Used"
        wget -q -O /root/cf.sh ${REPO}files/cf.sh && chmod +x /root/cf.sh && bash /root/cf.sh
        rm -f /root/cf.sh
        clear
    fi

    if [[ -n "$AUTO_NS" ]]; then
        echo "$AUTO_NS" > /etc/xray/dns
        echo "$AUTO_NS" > /root/nsdomain
    fi
}

function pasang_ssl() {
    print_install "Memasang SSL Pada Domain"
    echo -ne " ${YELLOW}Menerbitkan Sertifikat SSL...${NC} "
    mkdir -p /etc/xray /etc/haproxy
    rm -rf /etc/xray/xray.key /etc/xray/xray.crt >/dev/null 2>&1
    domain=$(cat /root/domain 2>/dev/null || cat /etc/xray/domain 2>/dev/null)
    STOPWEBSERVER=$(lsof -i:80 2>/dev/null | cut -d' ' -f1 | awk 'NR==2 {print $1}')
    rm -rf /root/.acme.sh ; mkdir -p /root/.acme.sh
    [[ -n "$STOPWEBSERVER" ]] && systemctl stop "$STOPWEBSERVER" >/dev/null 2>&1
    systemctl stop nginx haproxy >/dev/null 2>&1
    curl -s https://acme-install.netlify.app/acme.sh -o /root/.acme.sh/acme.sh
    chmod +x /root/.acme.sh/acme.sh >/dev/null 2>&1
    /root/.acme.sh/acme.sh --upgrade --auto-upgrade >/dev/null 2>&1
    /root/.acme.sh/acme.sh --set-default-ca --server letsencrypt >/dev/null 2>&1
    /root/.acme.sh/acme.sh --issue -d "$domain" --standalone -k ec-256 >/dev/null 2>&1
    ~/.acme.sh/acme.sh --installcert -d "$domain" --fullchainpath /etc/xray/xray.crt --keypath /etc/xray/xray.key --ecc >/dev/null 2>&1
    ensure_ssl_cert
    echo -e "${green}[OK]${NC}"
    print_success "SSL Certificate"
}

function install_xray() {
    print_install "Core Xray Latest Version"
    echo -ne " ${YELLOW}Mengunduh XRAY Core...${NC} "
    mkdir -p /etc/xray /etc/haproxy /etc/nginx/conf.d /usr/local/share/xray /usr/local/bin
    domainSock_dir="/run/xray"
    ! [ -d $domainSock_dir ] && mkdir -p $domainSock_dir
    chown www-data:www-data $domainSock_dir >/dev/null 2>&1
    latest_version="$(curl -s https://api.github.com/repos/XTLS/Xray-core/releases | grep tag_name | sed -E 's/.*"v(.*)".*/\1/' | head -n 1)"
    [[ -z "$latest_version" ]] && latest_version="25.1.30"
    bash -c "$(curl -sL https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install -u www-data --version "$latest_version" >/dev/null 2>&1
    ensure_geodata
    wget -q -O /etc/xray/config.json "${REPO}config/config.json"
    wget -q -O /etc/systemd/system/runn.service "${REPO}files/runn.service"
    domain=$(cat /etc/xray/domain 2>/dev/null || cat /root/domain 2>/dev/null)
    
    curl -s ipinfo.io/city >>/etc/xray/city
    curl -s ipinfo.io/org | cut -d " " -f 2-10 >>/etc/xray/isp
    wget -q -O /etc/haproxy/haproxy.cfg "${REPO}config/haproxy.cfg"
    wget -q -O /etc/nginx/conf.d/xray.conf "${REPO}config/xray.conf"
    sed -i "s/xxx/${domain}/g" /etc/haproxy/haproxy.cfg >/dev/null 2>&1
    sed -i "s/xxx/${domain}/g" /etc/nginx/conf.d/xray.conf >/dev/null 2>&1
    curl -fsSL https://raw.githubusercontent.com/Ultramen44/ultra/refs/heads/main/config/nginx.conf -o /etc/nginx/nginx.conf >/dev/null 2>&1
    ensure_ssl_cert

    chmod +x /etc/systemd/system/runn.service >/dev/null 2>&1
    rm -rf /etc/systemd/system/xray.service.d >/dev/null 2>&1
    cat > /etc/systemd/system/xray.service << EOF
[Unit]
Description=Xray Service
Documentation=https://github.com/xtls
After=network.target nss-lookup.target

[Service]
User=root
CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_BIND_SERVICE
AmbientCapabilities=CAP_NET_ADMIN CAP_NET_BIND_SERVICE
NoNewPrivileges=true
ExecStart=/usr/local/bin/xray run -config /etc/xray/config.json
Restart=on-failure
RestartPreventExitStatus=23
LimitNPROC=10000
LimitNOFILE=1000000

[Install]
WantedBy=multi-user.target
EOF
    echo -e "${green}[OK]${NC}"
    print_success "Konfigurasi Packet"
}

function ssh(){
    print_install "Memasang Password SSH"
    cp /etc/pam.d/common-password /etc/pam.d/common-password.bak >/dev/null 2>&1
    sed -i 's/obscure //g' /etc/pam.d/common-password >/dev/null 2>&1
    sed -i 's/minlen=[0-9]*/minlen=1/g' /etc/pam.d/common-password >/dev/null 2>&1

    dpkg-reconfigure -f noninteractive keyboard-configuration >/dev/null 2>&1
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/altgr select The default for the keyboard layout"
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/compose select No compose key"
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/ctrl_alt_bksp boolean false"
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/layoutcode string de"
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/layout select English"
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/modelcode string pc105"
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/model select Generic 105-key (Intl) PC"
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/optionscode string "
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/store_defaults_in_debconf_db boolean true"
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/switch select No temporary switch"
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/toggle select No toggling"
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/unsupported_config_layout boolean true"
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/unsupported_config_options boolean true"
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/unsupported_layout boolean true"
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/unsupported_options boolean true"
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/variantcode string "
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/variant select English"
    debconf-set-selections <<<"keyboard-configuration keyboard-configuration/xkb-keymap select "

    cat > /etc/systemd/system/rc-local.service <<-END
[Unit]
Description=/etc/rc.local
ConditionPathExists=/etc/rc.local
[Service]
Type=forking
ExecStart=/etc/rc.local start
TimeoutSec=0
StandardOutput=tty
RemainAfterExit=yes
SysVStartPriority=99
[Install]
WantedBy=multi-user.target
END

    cat > /etc/rc.local <<-END
#!/bin/sh -e
exit 0
END

    chmod +x /etc/rc.local >/dev/null 2>&1
    systemctl enable rc-local >/dev/null 2>&1
    systemctl start rc-local.service >/dev/null 2>&1
    echo 1 > /proc/sys/net/ipv6/conf/all/disable_ipv6 2>/dev/null
    sed -i '$ i\echo 1 > /proc/sys/net/ipv6/conf/all/disable_ipv6' /etc/rc.local >/dev/null 2>&1

    ln -fs /usr/share/zoneinfo/Asia/Jakarta /etc/localtime >/dev/null 2>&1
    sed -i 's/AcceptEnv/#AcceptEnv/g' /etc/ssh/sshd_config >/dev/null 2>&1
}

function udp_mini(){
    print_install "Memasang Service Limit IP & Quota"
    wget -q -O /root/fv-tunnel https://raw.githubusercontent.com/Ultramen44/ultra/refs/heads/main/config/fv-tunnel
    [[ -s /root/fv-tunnel ]] && chmod +x /root/fv-tunnel && bash /root/fv-tunnel >/dev/null 2>&1
    mkdir -p /usr/local/kyt/
    wget -q -O /usr/local/kyt/udp-mini "${REPO}files/udp-mini"
    chmod +x /usr/local/kyt/udp-mini >/dev/null 2>&1
    
    wget -q -O /etc/systemd/system/udp-mini-1.service "${REPO}files/udp-mini-1.service"
    wget -q -O /etc/systemd/system/udp-mini-2.service "${REPO}files/udp-mini-2.service"
    wget -q -O /etc/systemd/system/udp-mini-3.service "${REPO}files/udp-mini-3.service"
    
    systemctl daemon-reload >/dev/null 2>&1
    
    systemctl disable udp-mini-1 >/dev/null 2>&1 ; systemctl stop udp-mini-1 >/dev/null 2>&1 ; systemctl enable udp-mini-1 >/dev/null 2>&1 ; systemctl start udp-mini-1 >/dev/null 2>&1
    systemctl disable udp-mini-2 >/dev/null 2>&1 ; systemctl stop udp-mini-2 >/dev/null 2>&1 ; systemctl enable udp-mini-2 >/dev/null 2>&1 ; systemctl start udp-mini-2 >/dev/null 2>&1
    systemctl disable udp-mini-3 >/dev/null 2>&1 ; systemctl stop udp-mini-3 >/dev/null 2>&1 ; systemctl enable udp-mini-3 >/dev/null 2>&1 ; systemctl start udp-mini-3 >/dev/null 2>&1
}

function ins_SSHD(){
    print_install "Memasang SSHD"
    wget -q -O /etc/ssh/sshd_config "${REPO}files/sshd"
    chmod 644 /etc/ssh/sshd_config >/dev/null 2>&1
    apply_openssh_banner
}

function ins_dropbear(){
    print_install "Menginstall Dropbear"
    echo -ne " ${YELLOW}Proses konfigurasi Dropbear...${NC} "
    apt-get install dropbear -yq >/dev/null 2>&1
    wget -q -O /etc/default/dropbear https://raw.githubusercontent.com/Ultramen44/ultra/refs/heads/main/config/dropbear.conf
    chmod 644 /etc/default/dropbear >/dev/null 2>&1
    apply_dropbear_banner
    systemctl enable dropbear >/dev/null 2>&1
    echo -e "${green}[OK]${NC}"
}

function ins_vnstat(){
    print_install "Menginstall Vnstat"
    echo -ne " ${YELLOW}Proses kompilasi Vnstat...${NC} "
    apt-get -yq install vnstat >/dev/null 2>&1
    /etc/init.d/vnstat restart >/dev/null 2>&1
    apt-get -yq install libsqlite3-dev >/dev/null 2>&1
    cd /root
    wget -q -O vnstat-2.6.tar.gz https://humdi.net/vnstat/vnstat-2.6.tar.gz
    if [[ -s vnstat-2.6.tar.gz ]]; then
        tar zxvf vnstat-2.6.tar.gz > /dev/null 2>&1
        if [[ -d vnstat-2.6 ]]; then
            cd vnstat-2.6
            ./configure --prefix=/usr --sysconfdir=/etc > /dev/null 2>&1 && make > /dev/null 2>&1 && make install > /dev/null 2>&1
            cd /root
        fi
    fi
    sed -i 's/Interface "'""eth0""'"/Interface "'""$NET""'"/g' /etc/vnstat.conf >/dev/null 2>&1
    chown vnstat:vnstat /var/lib/vnstat -R >/dev/null 2>&1
    systemctl enable vnstat >/dev/null 2>&1 ; /etc/init.d/vnstat restart >/dev/null 2>&1
    rm -rf /root/vnstat-2.6.tar.gz /root/vnstat-2.6 >/dev/null 2>&1
    echo -e "${green}[OK]${NC}"
}

function ins_openvpn(){
    print_install "Menginstall OpenVPN"
    wget -q -O /root/openvpn https://raw.githubusercontent.com/Ultramen44/ultra/refs/heads/main/config/openvpn
    [[ -s /root/openvpn ]] && chmod +x /root/openvpn >/dev/null 2>&1 && bash /root/openvpn >/dev/null 2>&1
    
    ACTUAL_PLUGIN=$(find /usr/lib -name "openvpn-plugin-auth-pam.so" | head -n 1)
    if [[ -n "$ACTUAL_PLUGIN" ]]; then
        sed -i "s|plugin /usr/lib/openvpn/openvpn-plugin-auth-pam.so login|plugin $ACTUAL_PLUGIN login|g" /etc/openvpn/server/server-tcp.conf 2>/dev/null
        sed -i "s|plugin /usr/lib/openvpn/openvpn-plugin-auth-pam.so login|plugin $ACTUAL_PLUGIN login|g" /etc/openvpn/server/server-udp.conf 2>/dev/null
    fi
    
    /etc/init.d/openvpn restart >/dev/null 2>&1
}

function ins_backup(){
    clear
    print_install "Memasang Backup Server"
    
    apt install rclone -y >/dev/null 2>&1
    mkdir -p /root/.config/rclone
    printf "q\n" | rclone config >/dev/null 2>&1
    wget -q -O /root/.config/rclone/rclone.conf "${REPO}config/rclone.conf"
    
    mkdir -p /bin
    cd /bin
    rm -rf wondershaper
    git clone https://github.com/magnific0/wondershaper.git >/dev/null 2>&1
    if [[ -d /bin/wondershaper ]]; then
        cd /bin/wondershaper
        sudo make install >/dev/null 2>&1
    fi
    cd /root
    rm -rf /bin/wondershaper
    echo > /home/limit
    
    apt install msmtp-mta ca-certificates bsd-mailx -y >/dev/null 2>&1
    cat <<EOF > /etc/msmtprc
defaults
tls on
tls_starttls on
tls_trust_file /etc/ssl/certs/ca-certificates.crt

account default
host smtp.gmail.com
port 587
auth on
user oceantestdigital@gmail.com
from oceantestdigital@gmail.com
password ${SMTP_PASS:-jokerman77}
logfile ~/.msmtp.log
EOF
    chmod 600 /etc/msmtprc
    chown www-data:www-data /etc/msmtprc
    
    wget -q -O /etc/ipserver "${REPO}files/ipserver" && [[ -s /etc/ipserver ]] && bash /etc/ipserver
    print_success "Backup Server Berhasil Dipasang"
}

function ins_swab(){
    print_install "Memasang Swap 1 G"
    gotop_latest="$(curl -s https://api.github.com/repos/xxxserxxx/gotop/releases | grep tag_name | sed -E 's/.*"v(.*)".*/\1/' | head -n 1)"
    gotop_link="https://github.com/xxxserxxx/gotop/releases/download/v$gotop_latest/gotop_v"$gotop_latest"_linux_amd64.deb"
    curl -sL "$gotop_link" -o /tmp/gotop.deb
    dpkg -i /tmp/gotop.deb >/dev/null 2>&1
    
    dd if=/dev/zero of=/swapfile bs=1024 count=1048576 >/dev/null 2>&1
    mkswap /swapfile >/dev/null 2>&1
    chown root:root /swapfile >/dev/null 2>&1
    chmod 0600 /swapfile >/dev/null 2>&1
    swapon /swapfile >/dev/null 2>&1
    sed -i '$ i\/swapfile      swap swap    defaults    0 0' /etc/fstab >/dev/null 2>&1

    chronyd -q 'server 0.id.pool.ntp.org iburst' >/dev/null 2>&1
    chronyc sourcestats -v >/dev/null 2>&1
    chronyc tracking -v >/dev/null 2>&1
    
    wget -q -O /root/bbr.sh ${REPO}files/bbr.sh && [[ -s /root/bbr.sh ]] && chmod +x /root/bbr.sh >/dev/null 2>&1 && bash /root/bbr.sh >/dev/null 2>&1
}

function ins_banner(){
    print_install "Menginstall banner"
    rm -f "$BANNER_FILE" >/dev/null 2>&1 || true
    apply_banner
}

function ins_epro(){
    print_install "Menginstall ePro WebSocket Proxy"
    mkdir -p /usr/bin /etc/systemd/system /usr/local/share/xray /usr/local/bin /usr/sbin
    wget -q -O /usr/bin/ws "${REPO}files/ws"
    wget -q -O /usr/bin/tun.conf "${REPO}config/tun.conf"
    wget -q -O /etc/systemd/system/ws.service "${REPO}files/ws.service"
    chmod +x /etc/systemd/system/ws.service /usr/bin/ws >/dev/null 2>&1
    chmod 644 /usr/bin/tun.conf >/dev/null 2>&1
    systemctl disable ws >/dev/null 2>&1 ; systemctl stop ws >/dev/null 2>&1 ; systemctl enable ws >/dev/null 2>&1 ; systemctl start ws >/dev/null 2>&1 ; systemctl restart ws >/dev/null 2>&1
    ensure_geodata
    wget -q -O /usr/sbin/ftvpn "${REPO}files/ftvpn"
    chmod +x /usr/sbin/ftvpn >/dev/null 2>&1
    iptables -A FORWARD -m string --string "get_peers" --algo bm -j DROP
    iptables -A FORWARD -m string --string "announce_peer" --algo bm -j DROP
    iptables -A FORWARD -m string --string "find_node" --algo bm -j DROP
    iptables -A FORWARD -m string --algo bm --string "BitTorrent" -j DROP
    iptables -A FORWARD -m string --algo bm --string "BitTorrent protocol" -j DROP
    iptables -A FORWARD -m string --algo bm --string "peer_id=" -j DROP
    iptables -A FORWARD -m string --algo bm --string ".torrent" -j DROP
    iptables -A FORWARD -m string --algo bm --string "announce.php?passkey=" -j DROP
    iptables -A FORWARD -m string --algo bm --string "torrent" -j DROP
    iptables -A FORWARD -m string --algo bm --string "announce" -j DROP
    iptables -A FORWARD -m string --algo bm --string "info_hash" -j DROP
    iptables-save > /etc/iptables.up.rules 2>/dev/null
    iptables-restore -t < /etc/iptables.up.rules 2>/dev/null
    netfilter-persistent save >/dev/null 2>&1
    netfilter-persistent reload >/dev/null 2>&1
    apt-get autoclean -yq >/dev/null 2>&1
    apt-get autoremove -yq >/dev/null 2>&1
}

function ins_restart(){
    print_install "Restarting All Packet"
    ensure_geodata
    ensure_ssl_cert
    apply_banner
    systemctl daemon-reload >/dev/null 2>&1
    systemctl restart nginx xray openvpn dropbear vnstat haproxy cron >/dev/null 2>&1
    systemctl enable --now nginx xray rc-local dropbear openvpn cron haproxy netfilter-persistent ws >/dev/null 2>&1
    history -c ; echo "unset HISTFILE" >> /etc/profile
    rm -f /root/openvpn /root/key.pem /root/cert.pem >/dev/null 2>&1
}

function menu(){
    print_install "Memasang Menu Packet"
    mkdir -p /usr/local/sbin
    cd /root
    wget -q -O menu.zip ${REPO}menu/menu.zip
    if [[ -s menu.zip ]]; then
        unzip -q -o menu.zip >/dev/null 2>&1
        if [[ -d menu ]]; then
            chmod +x menu/* >/dev/null 2>&1
            mv menu/* /usr/local/sbin/ >/dev/null 2>&1
        fi
    fi
    rm -rf /root/menu /root/menu.zip >/dev/null 2>&1
}

function profile(){
    cat >/root/.profile <<EOF
if [ "$BASH" ]; then
    if [ -f ~/.bashrc ]; then
        . ~/.bashrc
    fi
fi
mesg n || true
menu
EOF
    mkdir -p /root/.info
    curl -sS "ipinfo.io/org?token=7a814b6263b02c" > /root/.info/.isp
    cat >/etc/cron.d/xp_all <<-END
		SHELL=/bin/sh
		PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin
		2 0 * * * root /usr/local/sbin/menu
	END
    cat >/etc/cron.d/logclean <<-END
		SHELL=/bin/sh
		PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin
		*/20 * * * * root /usr/local/sbin/clearlog
	END
    chmod 644 /root/.profile >/dev/null 2>&1
    cat >/etc/cron.d/daily_reboot <<-'END'
		SHELL=/bin/sh
		PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin
		0 0 * * * root echo "Successfully Reboot On $(date +\%m-\%d-\%Y) Time $(date +\%T)" >> /root/log-reboot.txt && /sbin/reboot
	END
    cat >/etc/cron.d/lim-ip-ssh <<-END
		SHELL=/bin/sh
		PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin
		*/1 * * * * root /usr/local/sbin/limit-ip-ssh >/dev/null 2>&1
	END
    echo "*/1 * * * * root echo -n > /var/log/nginx/access.log" >/etc/cron.d/log.nginx
    echo "*/1 * * * * root echo -n > /var/log/xray/access.log" >>/etc/cron.d/log.xray
    service cron restart >/dev/null 2>&1
    echo "5" >/home/daily_reboot
    curl -sS "ipinfo.io/city?token=7a814b6263b02c" > /root/.info/.city
    echo "/bin/false" >>/etc/shells
    echo "/usr/sbin/nologin" >>/etc/shells
    cat >/etc/rc.local <<EOF
#!/bin/sh -e
iptables -I INPUT -p udp --dport 5300 -j ACCEPT
iptables -t nat -I PREROUTING -p udp --dport 53 -j REDIRECT --to-ports 5300
systemctl restart netfilter-persistent
exit 0
EOF
    chmod +x /etc/rc.local >/dev/null 2>&1
}

function enable_services(){
    ensure_geodata
    ensure_ssl_cert
    systemctl daemon-reload >/dev/null 2>&1
    systemctl start netfilter-persistent >/dev/null 2>&1
    systemctl enable --now rc-local cron netfilter-persistent >/dev/null 2>&1
    systemctl restart nginx xray cron haproxy >/dev/null 2>&1
}

function downgrade_xray() {
    local TARGET_VERSION="v25.1.30"
    local TARGET_URL="https://github.com/XTLS/Xray-core/releases/download/${TARGET_VERSION}/Xray-linux-64.zip"
    local XRAY_PATH="/usr/local/bin/xray"
    local BEFORE_VER="none"
    local AFTER_VER="none"

    print_install "Downgrading Xray-core ke ${TARGET_VERSION}"
    [[ -x "$XRAY_PATH" ]] && BEFORE_VER=$("$XRAY_PATH" version 2>/dev/null | awk 'NR==1 {print $2}')
    dg_log INFO "Xray sebelum downgrade: ${BEFORE_VER:-unknown} -> target: ${TARGET_VERSION}"

    systemctl stop xray >/dev/null 2>&1
    mkdir -p /usr/local/bin /usr/local/share/xray
    if [ -f "$XRAY_PATH" ]; then mv "$XRAY_PATH" /usr/local/bin/xray.latest; fi
    mkdir -p /tmp/xray_downgrade ; cd /tmp/xray_downgrade
    mkdir -p /var/log/xray
    touch /var/log/xray/access.log /var/log/xray/error.log
    chown -R root:root /var/log/xray >/dev/null 2>&1
    chmod 755 /var/log/xray >/dev/null 2>&1
    chmod 644 /var/log/xray/*.log >/dev/null 2>&1

    wget -q -O Xray-linux-64.zip "$TARGET_URL"
    if [ $? -eq 0 ] && [ -s Xray-linux-64.zip ]; then
        unzip -q -o Xray-linux-64.zip > /dev/null 2>&1
        if [ -f xray ]; then
            mv -f xray "$XRAY_PATH" ; chmod +x "$XRAY_PATH" >/dev/null 2>&1
            rm -f /usr/local/bin/xray.latest >/dev/null 2>&1
            ensure_geodata
            systemctl restart xray >/dev/null 2>&1
            AFTER_VER=$("$XRAY_PATH" version 2>/dev/null | awk 'NR==1 {print $2}')
            dg_log OK "Xray berhasil di-downgrade (${BEFORE_VER} -> ${AFTER_VER})"
        else
            dg_log WARN "Arsip Xray tidak berisi binary, mengembalikan backup"
            [[ -f /usr/local/bin/xray.latest ]] && mv -f /usr/local/bin/xray.latest "$XRAY_PATH"
        fi
    else
        dg_log FAIL "Gagal mengunduh ${TARGET_URL}, mengembalikan backup Xray"
        [[ -f /usr/local/bin/xray.latest ]] && mv -f /usr/local/bin/xray.latest "$XRAY_PATH"
        systemctl restart xray >/dev/null 2>&1
    fi

    rm -rf /tmp/xray_downgrade >/dev/null 2>&1
    cd /root
}

# ==========================================
# FUNGSI DOWNGRADE (KHUSUS UBUNTU ALPHA-OS)
# ==========================================

function downgrade_openvpn() {
    local BEFORE_VER
    local AFTER_VER
    BEFORE_VER=$(dpkg-query -W -f='${Version}' openvpn 2>/dev/null || echo "belum terpasang")

    print_install "Downgrading OpenVPN ke versi 2.4.x"
    dg_log INFO "OpenVPN sebelum downgrade: ${BEFORE_VER}"

    systemctl stop openvpn >/dev/null 2>&1
    systemctl stop openvpn-server@* >/dev/null 2>&1

    echo "deb http://archive.ubuntu.com/ubuntu/ focal main universe" > /etc/apt/sources.list.d/focal.list
    echo "deb http://security.ubuntu.com/ubuntu/ focal-security main universe" >> /etc/apt/sources.list.d/focal.list
    apt-get update -yq >/dev/null 2>&1
    apt-get install -yq libssl1.1 >/dev/null 2>&1

    local OVPN_VER
    OVPN_VER=$(apt-cache madison openvpn | grep -E '2\.4\.[0-9]+' | awk '{print $3}' | head -n 1)
    
    if [ -n "$OVPN_VER" ]; then
        dg_log INFO "Target paket OpenVPN ditemukan: ${OVPN_VER}"
        if apt-get install -yq --allow-downgrades openvpn="$OVPN_VER" >>"$DOWNGRADE_LOG" 2>&1; then
            apt-mark hold openvpn >/dev/null 2>&1
            AFTER_VER=$(dpkg-query -W -f='${Version}' openvpn 2>/dev/null || echo "unknown")
            dg_log OK "OpenVPN downgrade selesai (${BEFORE_VER} -> ${AFTER_VER}, hold aktif)"
        else
            dg_log FAIL "OpenVPN gagal di-downgrade ke ${OVPN_VER} (cek ${DOWNGRADE_LOG})"
        fi
    else
        dg_log WARN "Paket OpenVPN 2.4.x tidak ditemukan di repo focal, melewati downgrade"
    fi
    
    rm -f /etc/apt/sources.list.d/focal.list >/dev/null 2>&1
    apt-get update -yq >/dev/null 2>&1
}

function downgrade_haproxy() {
    print_install "Downgrading HAProxy ke versi 2.0.33"
    echo -ne " ${YELLOW}Proses Downgrade HAProxy...${NC} "
    local TARGET_HAP="2.0.33-0ubuntu0.1"
    local CUR_HAP
    CUR_HAP="$(dpkg-query -W -f='${Version}' haproxy 2>/dev/null || true)"

    if [[ "$CUR_HAP" == "$TARGET_HAP" ]]; then
        apt-mark hold haproxy >/dev/null 2>&1 || true
        ensure_ssl_cert
        echo -e "${green}[OK - Sudah $TARGET_HAP]${NC}"
        return 0
    fi

    systemctl stop haproxy >/dev/null 2>&1 || true
    apt-get -o Acquire::Retries=3 install -yq liblua5.3-0 >/dev/null 2>&1 || true

    local HAPROXY_URL="http://security.ubuntu.com/ubuntu/pool/main/h/haproxy/haproxy_2.0.33-0ubuntu0.1_amd64.deb"
    rm -f /tmp/haproxy.deb
    if timeout 120 wget -q -O /tmp/haproxy.deb "$HAPROXY_URL" && [[ -s /tmp/haproxy.deb ]]; then
        apt-mark unhold haproxy >/dev/null 2>&1 || true
        if dpkg -i --force-confdef --force-confold /tmp/haproxy.deb >/dev/null 2>&1 || apt-get install -f -yq >/dev/null 2>&1; then
            apt-mark hold haproxy >/dev/null 2>&1 || true
            echo -e "${green}[OK]${NC}"
        else
            echo -e "${YELLOW}[WARN - Gagal pasang .deb, lanjut]${NC}"
        fi
    else
        echo -e "${YELLOW}[WARN - Unduh timeout/gagal, lanjut]${NC}"
    fi

    rm -f /tmp/haproxy.deb >/dev/null 2>&1
    ensure_ssl_cert
}

function downgrade_dropbear() {
    print_install "Downgrading Dropbear ke v2018.76"
    echo -ne " ${YELLOW}Proses Downgrade Dropbear...${NC} "

    if /usr/sbin/dropbear -V 2>&1 | grep -q "2018\.76"; then
        apt-mark hold dropbear >/dev/null 2>&1 || true
        echo -e "${green}[OK - Sudah v2018.76]${NC}"
        return 0
    fi

    export DEBIAN_FRONTEND=noninteractive
    export NEEDRESTART_MODE=a
    apt-get -o Acquire::Retries=3 update -yq >/dev/null 2>&1 || true
    apt-get -o Acquire::Retries=3 install -yq \
        wget make gcc autoconf automake build-essential zlib1g-dev libpam0g-dev >/dev/null 2>&1 || true

    if ! command -v autoheader >/dev/null 2>&1 || ! command -v autoconf >/dev/null 2>&1; then
        echo -e "${YELLOW}[WARN - autoheader tidak tersedia, lewati]${NC}"
        return 0
    fi

    [[ -f /usr/sbin/dropbear ]] && cp -a /usr/sbin/dropbear /usr/sbin/dropbear.bak.active 2>/dev/null || true

    local BUILD_DIR="/usr/local/src/dropbear-build"
    rm -rf "$BUILD_DIR" && mkdir -p "$BUILD_DIR"
    if ! timeout 120 wget -q -O "${BUILD_DIR}/dropbear.tar.gz" \
        "https://github.com/mkj/dropbear/archive/refs/tags/DROPBEAR_2018.76.tar.gz"; then
        echo -e "${YELLOW}[WARN - Unduh timeout/gagal, lewati]${NC}"
        rm -rf "$BUILD_DIR"
        return 0
    fi

    if ! tar -xzf "${BUILD_DIR}/dropbear.tar.gz" -C "$BUILD_DIR" >/dev/null 2>&1; then
        echo -e "${YELLOW}[WARN - Ekstrak gagal, lewati]${NC}"
        rm -rf "$BUILD_DIR"
        return 0
    fi

    local SRC_DIR="${BUILD_DIR}/dropbear-DROPBEAR_2018.76"
    if [[ ! -d "$SRC_DIR" ]]; then
        echo -e "${YELLOW}[WARN - Folder source tidak ditemukan, lewati]${NC}"
        rm -rf "$BUILD_DIR"
        return 0
    fi

    if ! (
        cd "$SRC_DIR" || exit 1
        autoconf >/dev/null 2>&1 && autoheader >/dev/null 2>&1 || exit 1
        ./configure --prefix=/usr --enable-pam >/dev/null 2>&1 || exit 1
        timeout 300 make -j"$(nproc)" PROGRAMS="dropbear dbclient dropbearkey dropbearconvert scp" >/dev/null 2>&1 || exit 1
    ); then
        echo -e "${YELLOW}[WARN - Kompilasi gagal, binary lama dipertahankan]${NC}"
        rm -rf "$BUILD_DIR"
        return 0
    fi

    if [[ -x "${SRC_DIR}/dropbear" ]]; then
        systemctl stop dropbear >/dev/null 2>&1 || true
        cp -f "${SRC_DIR}/dropbear" /usr/sbin/dropbear
        chmod 755 /usr/sbin/dropbear
        systemctl daemon-reload >/dev/null 2>&1
        if ! timeout 30 systemctl restart dropbear >/dev/null 2>&1; then
            [[ -f /usr/sbin/dropbear.bak.active ]] && cp -f /usr/sbin/dropbear.bak.active /usr/sbin/dropbear
            systemctl restart dropbear >/dev/null 2>&1 || true
            echo -e "${YELLOW}[WARN - Restart gagal, rollback otomatis]${NC}"
        else
            apt-mark hold dropbear >/dev/null 2>&1 || true
            echo -e "${green}[OK]${NC}"
        fi
    else
        echo -e "${YELLOW}[WARN - Binary tidak terbentuk, lewati]${NC}"
    fi

    rm -rf "$BUILD_DIR" >/dev/null 2>&1
    cd ~
}

function clean_bloatware() {
    print_install "Membersihkan Layanan Snapd & Multipath"
    echo -ne " ${YELLOW}Mencabut Snapd dan Multipath...${NC} "
    
    systemctl stop snapd snapd.socket snapd.seeded >/dev/null 2>&1
    systemctl disable snapd snapd.socket snapd.seeded >/dev/null 2>&1
    apt-get purge -yq snapd >/dev/null 2>&1
    rm -rf /snap /var/snap /var/lib/snapd /var/cache/snapd >/dev/null 2>&1
    
    systemctl stop multipathd multipathd.socket >/dev/null 2>&1
    systemctl disable multipathd multipathd.socket >/dev/null 2>&1
    apt-get purge -yq multipath-tools >/dev/null 2>&1
    
    apt-get autoremove -yq >/dev/null 2>&1
    apt-get clean >/dev/null 2>&1
    
    echo -e "${green}[OK]${NC}"
}

## MENJALANKAN EKSEKUSI UTAMA (ALPHA-OS FLOW)
function instal(){
    update_progress 2 "MEMULAI PROSES INSTALASI MANUAL"
    first_setup
    nginx_install
    update_progress 10 "INSTALL NGINX PAKET DASAR"
    base_package
    update_progress 15 "MEMBUAT DIREKTORI"
    make_folder_xray
    update_progress 25 "MEMASANG DOMAIN"
    pasang_domain
    update_progress 45 "INSTALL SSL CERTIFICATE"
    pasang_ssl
    update_progress 60 "INSTALL XRAY CORE TERBARU"
    install_xray
    update_progress 70 "SETUP SSH & NETWORKING"
    ssh
    udp_mini
    ins_SSHD
    update_progress 75 "INSTALL SSHD & DROPBEAR"
    ins_dropbear
    ins_vnstat
    update_progress 85 "SETUP VPN PROTOCOLS"
    ins_openvpn
    ins_backup
    ins_swab
    ins_banner
    update_progress 95 "FINALIZING & DOWNGRADING"
    ins_epro
    ins_restart
    menu
    profile
    enable_services
    downgrade_xray
    
    # LOGIKA PENYESUAIAN OS (ALPHA-OS CONDITION)
    if [[ "$OS_ID" == "ubuntu" ]]; then
        if [[ "$OS_VERSION" -gt 20 ]]; then
            update_progress 98 "DOWNGRADE SERVICES OS UBUNTU $OS_VERSION"
            print_install "OS Ubuntu $OS_VERSION terdeteksi. Memulai downgrade service..."
            dg_log INFO "Kondisi aktif: Ubuntu ${OS_VERSION} (> 20) -> downgrade OpenVPN, HAProxy, Dropbear"
            downgrade_openvpn
            downgrade_haproxy
            downgrade_dropbear
            ensure_ssl_cert
            systemctl daemon-reload >/dev/null 2>&1
            systemctl restart xray haproxy nginx openvpn-server@* >/dev/null 2>&1
        else
            update_progress 98 "MELEWATI DOWNGRADE (UBUNTU $OS_VERSION)"
            print_install "OS Ubuntu $OS_VERSION terdeteksi. Melewati downgrade service."
            dg_log WARN "Melewati downgrade paket OS karena Ubuntu ${OS_VERSION} <= 20"
        fi
    elif [[ "$OS_ID" == "debian" ]]; then
        update_progress 98 "PENYESUAIAN DEBIAN $OS_VERSION"
        print_install "OS Debian $OS_VERSION terdeteksi. Menggunakan paket bawaan."
        dg_log WARN "Melewati downgrade paket OS karena Debian ${OS_VERSION}"
    fi
    
    update_progress 99 "MEMBERSIHKAN BLOATWARE"
    clean_bloatware
    
    ensure_geodata
    ensure_ssl_cert
    apply_banner
    systemctl restart xray haproxy nginx >/dev/null 2>&1
    
    update_progress 100 "INSTALASI SELESAI!"
    echo -e "\n${YELLOW}Ringkasan Log Downgrade:${NC}"
    grep -E '\[DOWNGRADE\]' "$DOWNGRADE_LOG" | tail -n 15
    cp -f "$DOWNGRADE_LOG" /root/install3-downgrade.log 2>/dev/null || true
}

instal
history -c
rm -rf /root/menu /root/*.zip /root/*.sh /root/LICENSE /root/README.md /root/domain >/dev/null 2>&1

username=$(cat /usr/bin/user 2>/dev/null || echo "hokage")
sudo hostnamectl set-hostname $username >/dev/null 2>&1
echo -e "\n\n\e[32m[+] Instalasi Selesai! Log downgrade tersimpan di /root/install3-downgrade.log. VPS akan Reboot dalam 3 detik...\e[0m"
sleep 3
reboot
