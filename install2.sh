#!/bin/bash
# ==================================================
# SCRIPT BY HOKAGE LEGEND - SECURE EDITION (FULL MANUAL)
# ==================================================

clear
echo -e "\e[32m=== PENGATURAN KREDENSIAL MANUAL ===\e[0m"

# ---------------------------------------------------------
# INPUT DATA INTERAKTIF (MANUAL)
# ---------------------------------------------------------
echo -e "\e[33mSilakan masukkan data konfigurasi awal VPS Anda:\e[0m"
read -p "Masukkan NS Domain (Opsional/Enter jika tidak ada) : " AUTO_NS
read -p "Masukkan Password Email SMTP (App Password Google) : " AUTO_SMTP_PASS

# Memasukkan data ke environment sistem
export SMTP_PASS="$AUTO_SMTP_PASS"
export AUTO_NS="$AUTO_NS"

# Warna Output Terminal
Green="\e[92;1m"
RED="\033[31m"
YELLOW="\033[33m"
BLUE="\033[36m"
FONT="\033[0m"
GREENBG="\033[42;37m"
REDBG="\033[41;37m"
OK="${Green}--->${FONT}"
ERROR="${RED}[ERROR]${FONT}"
GRAY="\e[1;30m"
NC='\e[0m'
red='\e[1;31m'
green='\e[0;32m'
purple="\e[0;33m"

export IP=$( curl -sS icanhazip.com )
ipsaya=$(curl -sS ipv4.icanhazip.com)
data_server=$(curl -v --insecure --silent https://google.com/ 2>&1 | grep Date | sed -e 's/< Date: //')
date_list=$(date +"%Y-%m-%d" -d "$data_server")

# Banner
echo -e "${YELLOW}----------------------------------------------------------${NC}"
echo -e " WELCOME TO WONG NDEZO SCRIPT PREMIUM ${YELLOW}(${NC}${green}Stable Edition${NC}${YELLOW})${NC}"
echo -e " PROSES PENGECEKAN IP ADDRESS ANDA !!"
echo -e "${purple}----------------------------------------------------------${NC}"
echo -e " ›✅AUTHOR : ${green}WONG NDEZO SCRIPT® ${NC}${YELLOW}(${NC}${green}V 3.5${NC}${YELLOW})${NC}"
echo -e " ›✅DEVELOPER: WONG NDEZO STORE ${YELLOW}(${NC} 2025 ${YELLOW})${NC}"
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
if [[ $( cat /etc/os-release | grep -w ID | head -n1 | sed 's/=//g' | sed 's/"//g' | sed 's/ID//g' ) == "ubuntu" || $( cat /etc/os-release | grep -w ID | head -n1 | sed 's/=//g' | sed 's/"//g' | sed 's/ID//g' ) == "debian" ]]; then
    echo -e "${OK} Your OS Is Supported"
else
    echo -e "${ERROR} Your OS Is Not Supported"
    exit 1
fi

if [[ $IP == "" ]]; then
    echo -e "${ERROR} IP Address ( ${YELLOW}Not Detected${NC} )"
else
    echo -e "${OK} IP Address ( ${green}$IP${NC} )"
fi

# ==========================================
# SATPAM: VALIDASI IP KETAT SEBELUM INSTALL
# ==========================================
MYIP=$(curl -sS ipv4.icanhazip.com)
izinsc="https://raw.githubusercontent.com/Ultramen44/permision/main/ultra"

rm -f /usr/bin/user
rm -f /usr/bin/e

DATA_IZIN=$(curl -sL -H "Cache-Control: no-cache" "$izinsc")
CEK_IP=$(echo "$DATA_IZIN" | grep -w "$MYIP")

if [[ -z "$CEK_IP" ]]; then
    echo -e "\e[1;31m[ERROR] AKSES DITOLAK!\e[0m"
    echo -e "\e[1;33mIP VPS Anda ($MYIP) belum terdaftar di HOKAGE LEGEND.\e[0m"
    exit 1
fi

username=$(echo "$CEK_IP" | awk '{print $2}')
echo "$username" >/usr/bin/user

expx=$(echo "$CEK_IP" | awk '{print $3}')
echo "$expx" >/usr/bin/e
# ==========================================

if [ "${EUID}" -ne 0 ]; then
    echo "You need to run this script as root"
    exit 1
fi
if [ "$(systemd-detect-virt)" == "openvz" ]; then
    echo "OpenVZ is not supported"
    exit 1
fi

apt install ruby chrony wondershaper -y
gem install lolcat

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

function make_folder_xray() {
    print_install "Membuat direktori xray"
    mkdir -p /etc/xray
    curl -s ifconfig.me > /etc/xray/ipvps
    touch /etc/xray/domain
    mkdir -p /var/log/xray
    chown -R www-data:www-data /var/log/xray
    chmod +x /var/log/xray
    chmod 755 /var/log/xray
    touch /var/log/xray/access.log
    touch /var/log/xray/error.log
    chmod 644 /var/log/xray/*.log
    mkdir -p /var/lib/kyt >/dev/null 2>&1

    rm -rf /etc/vmess/.vmess.db /etc/vless/.vless.db /etc/trojan/.trojan.db /etc/shadowsocks/.shadowsocks.db /etc/ssh/.ssh.db /etc/bot/.bot.db /etc/user-create/user.log
    mkdir -p /etc/bot /etc/vmess /etc/vless /etc/trojan /etc/shadowsocks /etc/ssh /usr/bin/xray/ /var/www/html
    mkdir -p /etc/kyt/limit/{vmess,vless,trojan,ssh}/ip /etc/limit/{vmess,vless,trojan,ssh} /etc/user-create
    touch /etc/vmess/.vmess.db /etc/vless/.vless.db /etc/trojan/.trojan.db /etc/shadowsocks/.shadowsocks.db /etc/ssh/.ssh.db /etc/bot/.bot.db
    echo "& plughin Account" | tee -a /etc/vmess/.vmess.db /etc/vless/.vless.db /etc/trojan/.trojan.db /etc/shadowsocks/.shadowsocks.db /etc/ssh/.ssh.db >/dev/null
    echo "echo -e 'Vps Config User Account'" >> /etc/user-create/user.log
}

function first_setup(){
    timedatectl set-timezone Asia/Jakarta
    echo iptables-persistent iptables-persistent/autosave_v4 boolean true | debconf-set-selections
    echo iptables-persistent iptables-persistent/autosave_v6 boolean true | debconf-set-selections
    print_install "Setup Dependencies & Install HAProxy"
    apt update -y
    apt install -y --no-install-recommends software-properties-common curl gnupg2 lsb-release ca-certificates
    DEBIAN_FRONTEND=noninteractive apt install -y -o Dpkg::Options::="--force-confold" haproxy
    systemctl daemon-reload
    systemctl enable haproxy >/dev/null 2>&1
    systemctl restart haproxy >/dev/null 2>&1
    print_success "HAProxy Installed"
}

function nginx_install() {
    print_install "Setup nginx"
    apt -y install nginx 
}

function base_package() {
    print_install "Menginstall Packet Yang Dibutuhkan"
    apt install zip pwgen openssl netcat socat cron bash-completion figlet ruby sudo ntpdate -y
    systemctl enable chronyd ; systemctl restart chronyd ; systemctl enable chrony ; systemctl restart chrony
    ntpdate pool.ntp.org
    gem install lolcat
    sudo apt-get clean all && sudo apt-get autoremove -y
    sudo apt-get remove --purge exim4 ufw firewalld -y
    sudo apt-get install -y speedtest-cli vnstat libnss3-dev libnspr4-dev pkg-config libpam0g-dev libcap-ng-dev libcap-ng-utils libselinux1-dev libcurl4-nss-dev flex bison make libnss3-tools libevent-dev bc rsyslog dos2unix zlib1g-dev libssl-dev libsqlite3-dev sed dirmngr libxml-parser-perl build-essential gcc g++ python htop lsof tar wget curl ruby zip unzip p7zip-full python3-pip libc6 util-linux msmtp-mta ca-certificates bsd-mailx iptables iptables-persistent netfilter-persistent net-tools openssl gnupg gnupg2 lsb-release shc cmake git screen socat xz-utils apt-transport-https dnsutils jq openvpn easy-rsa
    print_success "Packet Yang Dibutuhkan"
}

# ---------------------------------------------------------
# FUNGSI PASANG DOMAIN INTERAKTIF (PERBAIKAN)
# ---------------------------------------------------------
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
        echo "IP=" >> /var/lib/kyt/ipvps.conf
        echo "$host1" > /etc/xray/domain
        echo "$host1" > /root/domain
        echo ""
    elif [[ $host == "2" ]]; then
        # Install CF Pointing
        wget -q ${REPO}files/cf.sh && chmod +x cf.sh && ./cf.sh
        rm -f /root/cf.sh
        clear
    else
        print_install "Random Subdomain/Domain is Used"
        wget -q ${REPO}files/cf.sh && chmod +x cf.sh && ./cf.sh
        rm -f /root/cf.sh
        clear
    fi

    # Memasang NS Domain jika diisi di awal
    if [[ -n "$AUTO_NS" ]]; then
        echo "$AUTO_NS" > /etc/xray/dns
        echo "$AUTO_NS" > /root/nsdomain
    fi
}

function pasang_ssl() {
    print_install "Memasang SSL Pada Domain"
    rm -rf /etc/xray/xray.key /etc/xray/xray.crt
    domain=$(cat /root/domain)
    STOPWEBSERVER=$(lsof -i:80 | cut -d' ' -f1 | awk 'NR==2 {print $1}')
    rm -rf /root/.acme.sh ; mkdir /root/.acme.sh
    systemctl stop $STOPWEBSERVER ; systemctl stop nginx
    curl https://acme-install.netlify.app/acme.sh -o /root/.acme.sh/acme.sh
    chmod +x /root/.acme.sh/acme.sh
    /root/.acme.sh/acme.sh --upgrade --auto-upgrade
    /root/.acme.sh/acme.sh --set-default-ca --server letsencrypt
    /root/.acme.sh/acme.sh --issue -d $domain --standalone -k ec-256
    ~/.acme.sh/acme.sh --installcert -d $domain --fullchainpath /etc/xray/xray.crt --keypath /etc/xray/xray.key --ecc
    chmod 600 /etc/xray/xray.key ; chmod 644 /etc/xray/xray.crt
    print_success "SSL Certificate"
}

function install_xray() {
    print_install "Core Xray Latest Version"
    domainSock_dir="/run/xray";! [ -d $domainSock_dir ] && mkdir  $domainSock_dir
    chown www-data.www-data $domainSock_dir
    latest_version="$(curl -s https://api.github.com/repos/XTLS/Xray-core/releases | grep tag_name | sed -E 's/.*"v(.*)".*/\1/' | head -n 1)"
    bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install -u www-data --version $latest_version
    wget -O /etc/xray/config.json "${REPO}config/config.json" >/dev/null 2>&1
    wget -O /etc/systemd/system/runn.service "${REPO}files/runn.service" >/dev/null 2>&1
    domain=$(cat /etc/xray/domain)
    
    curl -s ipinfo.io/city >>/etc/xray/city
    curl -s ipinfo.io/org | cut -d " " -f 2-10 >>/etc/xray/isp
    wget -O /etc/haproxy/haproxy.cfg "${REPO}config/haproxy.cfg" >/dev/null 2>&1
    wget -O /etc/nginx/conf.d/xray.conf "${REPO}config/xray.conf" >/dev/null 2>&1
    sed -i "s/xxx/${domain}/g" /etc/haproxy/haproxy.cfg
    sed -i "s/xxx/${domain}/g" /etc/nginx/conf.d/xray.conf
    sudo curl -fsSL https://raw.githubusercontent.com/Ultramen44/ultra/refs/heads/main/config/nginx.conf -o /etc/nginx/nginx.conf
    cat /etc/xray/xray.crt /etc/xray/xray.key | tee /etc/haproxy/hap.pem

    chmod +x /etc/systemd/system/runn.service
    rm -rf /etc/systemd/system/xray.service.d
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
    print_success "Konfigurasi Packet"
}

function ssh(){
    print_install "Memasang Password SSH"
    cp /etc/pam.d/common-password /etc/pam.d/common-password.bak
    sed -i 's/obscure //g' /etc/pam.d/common-password
    sed -i 's/minlen=[0-9]*/minlen=1/g' /etc/pam.d/common-password

    DEBIAN_FRONTEND=noninteractive dpkg-reconfigure keyboard-configuration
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

    chmod +x /etc/rc.local
    systemctl enable rc-local ; systemctl start rc-local.service
    echo 1 > /proc/sys/net/ipv6/conf/all/disable_ipv6
    sed -i '$ i\echo 1 > /proc/sys/net/ipv6/conf/all/disable_ipv6' /etc/rc.local

    ln -fs /usr/share/zoneinfo/Asia/Jakarta /etc/localtime
    sed -i 's/AcceptEnv/#AcceptEnv/g' /etc/ssh/sshd_config
}

function udp_mini(){
    print_install "Memasang Service Limit IP & Quota"
    wget -q https://raw.githubusercontent.com/Ultramen44/ultra/refs/heads/main/config/fv-tunnel && chmod +x fv-tunnel && ./fv-tunnel
    mkdir -p /usr/local/kyt/
    wget -q -O /usr/local/kyt/udp-mini "${REPO}files/udp-mini"
    chmod +x /usr/local/kyt/udp-mini
    
    wget -q -O /etc/systemd/system/udp-mini-1.service "${REPO}files/udp-mini-1.service"
    wget -q -O /etc/systemd/system/udp-mini-2.service "${REPO}files/udp-mini-2.service"
    wget -q -O /etc/systemd/system/udp-mini-3.service "${REPO}files/udp-mini-3.service"
    
    systemctl daemon-reload
    systemctl disable udp-mini-1 ; systemctl stop udp-mini-1 ; systemctl enable udp-mini-1 ; systemctl start udp-mini-1
    systemctl disable udp-mini-2 ; systemctl stop udp-mini-2 ; systemctl enable udp-mini-2 ; systemctl start udp-mini-2
    systemctl disable udp-mini-3 ; systemctl stop udp-mini-3 ; systemctl enable udp-mini-3 ; systemctl start udp-mini-3
}

function ins_SSHD(){
    print_install "Memasang SSHD"
    wget -q -O /etc/ssh/sshd_config "${REPO}files/sshd" >/dev/null 2>&1
    chmod 700 /etc/ssh/sshd_config
    systemctl restart ssh
}

function ins_dropbear(){
    print_install "Menginstall Dropbear"
    apt-get install dropbear -y
    wget -q -O /etc/default/dropbear https://raw.githubusercontent.com/Ultramen44/ultra/refs/heads/main/config/dropbear.conf
    chmod +x /etc/default/dropbear
    systemctl daemon-reload
    systemctl restart dropbear
    systemctl enable dropbear
}

function ins_vnstat(){
    print_install "Menginstall Vnstat"
    apt -y install vnstat > /dev/null 2>&1
    /etc/init.d/vnstat restart
    apt -y install libsqlite3-dev > /dev/null 2>&1
    wget -q https://humdi.net/vnstat/vnstat-2.6.tar.gz
    tar zxvf vnstat-2.6.tar.gz > /dev/null 2>&1
    cd vnstat-2.6
    ./configure --prefix=/usr --sysconfdir=/etc > /dev/null 2>&1 && make > /dev/null 2>&1 && make install > /dev/null 2>&1
    cd
    sed -i 's/Interface "'""eth0""'"/Interface "'""$NET""'"/g' /etc/vnstat.conf
    chown vnstat:vnstat /var/lib/vnstat -R
    systemctl enable vnstat ; /etc/init.d/vnstat restart
    rm -rf /root/vnstat-2.6.tar.gz /root/vnstat-2.6
}

function ins_openvpn(){
    print_install "Menginstall OpenVPN"
    wget -q -O openvpn https://raw.githubusercontent.com/Ultramen44/ultra/refs/heads/main/config/openvpn
    chmod +x openvpn && ./openvpn
    /etc/init.d/openvpn restart
}

# ---------------------------------------------------------
# FUNGSI BACKUP (TER-OPTIMASI & AMAN)
# ---------------------------------------------------------
function ins_backup(){
    clear
    print_install "Memasang Backup Server"
    
    # Install Rclone
    apt install rclone -y >/dev/null 2>&1
    mkdir -p /root/.config/rclone
    printf "q\n" | rclone config >/dev/null 2>&1
    wget -q -O /root/.config/rclone/rclone.conf "${REPO}config/rclone.conf"
    
    # Install Wondershaper
    cd /bin
    rm -rf wondershaper
    git clone https://github.com/magnific0/wondershaper.git >/dev/null 2>&1
    cd wondershaper
    sudo make install >/dev/null 2>&1
    cd /root
    rm -rf /bin/wondershaper
    echo > /home/limit
    
    # Setup SMTP (Aman & Dynamic)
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
    
    wget -q -O /etc/ipserver "${REPO}files/ipserver" && bash /etc/ipserver
    print_success "Backup Server Berhasil Dipasang"
}

function ins_swab(){
    print_install "Memasang Swap 1 G"
    gotop_latest="$(curl -s https://api.github.com/repos/xxxserxxx/gotop/releases | grep tag_name | sed -E 's/.*"v(.*)".*/\1/' | head -n 1)"
    gotop_link="https://github.com/xxxserxxx/gotop/releases/download/v$gotop_latest/gotop_v"$gotop_latest"_linux_amd64.deb"
    curl -sL "$gotop_link" -o /tmp/gotop.deb
    dpkg -i /tmp/gotop.deb >/dev/null 2>&1
    
    dd if=/dev/zero of=/swapfile bs=1024 count=1048576
    mkswap /swapfile ; chown root:root /swapfile ; chmod 0600 /swapfile >/dev/null 2>&1
    swapon /swapfile >/dev/null 2>&1
    sed -i '$ i\/swapfile      swap swap   defaults    0 0' /etc/fstab

    chronyd -q 'server 0.id.pool.ntp.org iburst'
    chronyc sourcestats -v ; chronyc tracking -v
    
    wget -q ${REPO}files/bbr.sh &&  chmod +x bbr.sh && ./bbr.sh
}

function ins_banner(){
    print_install "Menginstall banner"
    mkdir -p /usr/local/ddos
    echo "Banner /etc/kyt.txt" >>/etc/ssh/sshd_config
    sed -i 's@DROPBEAR_BANNER=""@DROPBEAR_BANNER="/etc/kyt.txt"@g' /etc/default/dropbear
    wget -q -O /etc/kyt.txt https://raw.githubusercontent.com/Ultramen44/ultra/refs/heads/main/files/issue.net
}

function ins_epro(){
    print_install "Menginstall ePro WebSocket Proxy"
    wget -q -O /usr/bin/ws "${REPO}files/ws"
    wget -q -O /usr/bin/tun.conf "${REPO}config/tun.conf"
    wget -q -O /etc/systemd/system/ws.service "${REPO}files/ws.service"
    chmod +x /etc/systemd/system/ws.service /usr/bin/ws
    chmod 644 /usr/bin/tun.conf
    systemctl disable ws ; systemctl stop ws ; systemctl enable ws ; systemctl start ws ; systemctl restart ws
    wget -q -O /usr/local/share/xray/geosite.dat "https://github.com/Loyalsoldier/v2ray-rules-dat/releases/latest/download/geosite.dat"
    wget -q -O /usr/local/share/xray/geoip.dat "https://github.com/Loyalsoldier/v2ray-rules-dat/releases/latest/download/geoip.dat"
    wget -q -O /usr/sbin/ftvpn "${REPO}files/ftvpn"
    chmod +x /usr/sbin/ftvpn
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
    iptables-save > /etc/iptables.up.rules
    iptables-restore -t < /etc/iptables.up.rules
    netfilter-persistent save ; netfilter-persistent reload
    apt autoclean -y >/dev/null 2>&1
    apt autoremove -y >/dev/null 2>&1
}

function ins_restart(){
    print_install "Restarting All Packet"
    systemctl daemon-reload
    systemctl restart nginx openvpn ssh dropbear vnstat haproxy cron
    systemctl enable --now nginx xray rc-local dropbear openvpn cron haproxy netfilter-persistent ws
    history -c ; echo "unset HISTFILE" >> /etc/profile
    rm -f /root/openvpn /root/key.pem /root/cert.pem
}

function menu(){
    print_install "Memasang Menu Packet"
    wget -q ${REPO}menu/menu.zip
    unzip -q menu.zip
    chmod +x menu/*
    mv menu/* /usr/local/sbin
    rm -rf menu menu.zip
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
    chmod 644 /root/.profile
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
    echo "*/1 * * * * root echo -n > /var/log/xray/access.log" >>/etc/log.xray
    service cron restart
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
    chmod +x /etc/rc.local
}

function enable_services(){
    systemctl daemon-reload
    systemctl start netfilter-persistent
    systemctl enable --now rc-local cron netfilter-persistent
    systemctl restart nginx xray cron haproxy
}

function downgrade_xray() {
    local TARGET_VERSION="v25.1.30"
    local TARGET_URL="https://github.com/XTLS/Xray-core/releases/download/${TARGET_VERSION}/Xray-linux-64.zip"
    local XRAY_PATH="/usr/local/bin/xray"
    systemctl stop xray
    if [ -f "$XRAY_PATH" ]; then mv $XRAY_PATH /usr/local/bin/xray.latest; fi
    mkdir -p /tmp/xray_downgrade ; cd /tmp/xray_downgrade
    mkdir -p /var/log/xray
	touch /var/log/xray/access.log
	touch /var/log/xray/error.log
	chown -R root:root /var/log/xray
	chmod 755 /var/log/xray
	chmod 644 /var/log/xray/*.log
    wget -q $TARGET_URL
    if [ $? -eq 0 ]; then
        unzip -q -o Xray-linux-64.zip > /dev/null 2>&1
        mv xray $XRAY_PATH ; chmod +x $XRAY_PATH
    else
        mv /usr/local/bin/xray.latest $XRAY_PATH
    fi
    rm -rf /tmp/xray_downgrade
    systemctl restart xray ; cd /root
}

# ==================================================
# EKSEKUSI PROSES INSTALASI
# ==================================================
function instal(){
    first_setup
    nginx_install
    base_package
    make_folder_xray
    pasang_domain
    pasang_ssl
    install_xray
    ssh
    udp_mini
    ins_SSHD
    ins_dropbear
    ins_vnstat
    ins_openvpn
    ins_backup
    ins_swab
    ins_banner
    ins_epro
    ins_restart
    menu
    profile
    enable_services
    downgrade_xray
}

# Menjalankan Instalasi Utama
instal

# Pembersihan File
history -c
rm -rf /root/menu /root/*.zip /root/*.sh /root/LICENSE /root/README.md /root/domain

username=$(cat /usr/bin/user 2>/dev/null || echo "NDEZO")
sudo hostnamectl set-hostname $username
echo -e "\n\n\e[32m[+] Instalasi Selesai! VPS akan Reboot dalam 3 detik...\e[0m"
sleep 3
reboot