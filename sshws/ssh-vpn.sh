#!/bin/bash
#
RED='\033[0;31m'
NC='\033[0m'
GREEN='\033[0;32m'
# ==================================================
# // FIXED FOR DEBIAN 13 BY KhaiVPN
# ==================================================

export DEBIAN_FRONTEND=noninteractive
MYIP=$(wget -qO- ipinfo.io/ip);
MYIP2="s/xxxxxxxxx/$MYIP/g";
NET=$(ip -o -4 route show to default | awk '{print $5}');
source /etc/os-release
ver=$VERSION_ID

# // Domain
domain=$(cat /root/domain)
websc=https://raw.githubusercontent.com/JinGGoVPN/DATA/main

# // detail nama perusahaan
country=MY
state=Malaysia
locality=Malaysia
organization=zakiii20211
organizationalunit=zakiii20211
commonname=zakiii20211.xyz
email=jinggovpn@gmail.com

# // FIX 1: JANGAN OVERWRITE PAM TERUS - NI PUNCA passwd ROSAK DEKAT DEBIAN 13
# Backup je, jangan wget common-password lama tu
cp /etc/pam.d/common-password /etc/pam.d/common-password.bak 2>/dev/null || true
# Kalau bos nak pakai file password bos tu, check dulu Debian berapa, baru apply
# wget -O /etc/pam.d/common-password "https://raw.githubusercontent.com/zakiii20211/NINJA/main/menu/password"

# // go to root
cd

# // Edit file /etc/systemd/system/rc-local.service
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

# // nano /etc/rc.local
cat > /etc/rc.local <<-END
#!/bin/sh -e
# rc.local
# By default this script does nothing.
exit 0
END

chmod +x /etc/rc.local
systemctl enable rc-local || true
systemctl start rc-local.service || true

# // disable ipv6
echo 1 > /proc/sys/net/ipv6/conf/all/disable_ipv6
sed -i '$ i\echo 1 > /proc/sys/net/ipv6/conf/all/disable_ipv6' /etc/rc.local

# // update
apt update -y || true
apt upgrade -y || true
apt-get remove --purge ufw firewalld -y || true
apt-get remove --purge exim4 -y || true

# // Install Requirements Tools - FIX 2: BUANG PACKAGE YANG DAH TAKDE DEKAT DEBIAN 13
apt install -y ruby python3 make cmake coreutils rsyslog net-tools zip unzip nano sed gnupg bc jq apt-transport-https build-essential dirmngr libxml-parser-perl git lsof libsqlite3-dev libz-dev gcc g++ libreadline-dev zlib1g-dev libssl-dev dos2unix pwgen openssl netcat-openbsd cron socat htop iftop vnstat || true
ln -sf /usr/bin/python3 /usr/bin/python || true
apt install -y tmux figlet dnsutils tcpdump || true
apt install -y fail2ban || true
# gem lolcat kadang fail dekat Debian 13, biar je kalau fail
gem install lolcat || true

echo "clear" >> .profile
echo "menu" >> .profile

# // set time GMT +7
ln -fs /usr/share/zoneinfo/Asia/Kuala_Lumpur /etc/localtime
date

ufw disable || true

mkdir -p /usr/local/etc/xray/
touch /usr/local/etc/xray/vless.txt

# Generate certificates
mkdir -p /root/.acme.sh
curl https://acme-install.netlify.app/acme.sh -o /root/.acme.sh/acme.sh || true
chmod +x /root/.acme.sh/acme.sh || true
/root/.acme.sh/acme.sh --set-default-ca --server letsencrypt || true
~/.acme.sh/acme.sh --issue -d $domain --standalone -k ec-256 || true
~/.acme.sh/acme.sh --installcert -d $domain --fullchainpath /usr/local/etc/xray/xray.crt --keypath /usr/local/etc/xray/xray.key --ecc || true
cd
sleep 1
clear

# // install badvpn
cd
wget -O /usr/bin/badvpn-udpgw "https://raw.githubusercontent.com/zakiii20211/NINJA/main/menu/badvpn-udpgw64" || true
chmod +x /usr/bin/badvpn-udpgw || true
for port in 7100 7200 7300 7400 7500 7600 7700 7800 7900; do
  sed -i "\$ i\screen -dmS badvpn badvpn-udpgw --listen-addr 127.0.0.1:$port --max-clients 500" /etc/rc.local
  screen -dmS badvpn badvpn-udpgw --listen-addr 127.0.0.1:$port --max-clients 500 || true
done

# // setting port ssh
cat > /etc/ssh/sshd_config <<EOF
Port 22
Port 2222
PermitRootLogin yes
PasswordAuthentication yes
PermitEmptyPasswords no
PubkeyAuthentication yes
AllowTcpForwarding yes
PermitTTY yes
X11Forwarding no
TCPKeepAlive yes
ClientAliveInterval 300
ClientAliveCountMax 2
MaxAuthTries 3
MaxSessions 10
MaxStartups 10:30:100
Subsystem       sftp    /usr/lib/openssh/sftp-server
UsePAM yes
ChallengeResponseAuthentication no
UseDNS no
Compression delayed
GSSAPIAuthentication no
SyslogFacility AUTH
LogLevel INFO
EOF

# // install dropbear
apt -y install dropbear || true
cat > /etc/default/dropbear <<EOF
NO_START=0
DROPBEAR_PORT=110
DROPBEAR_EXTRA_ARGS="-p 109"
EOF
echo "/bin/false" >> /etc/shells
echo "/usr/sbin/nologin" >> /etc/shells
/etc/init.d/dropbear restart || true

# // Setting Vnstat - FIX 3: JANGAN COMPILE VNSTAT 2.6 LAGI, PAKAI APT JE
apt -y install vnstat libsqlite3-dev || true
/etc/init.d/vnstat restart || true
if [ -n "$NET" ]; then
  vnstat -u -i $NET || true
  sed -i "s/Interface \"eth0\"/Interface \"$NET\"/g" /etc/vnstat.conf || true
fi
chown vnstat:vnstat /var/lib/vnstat -R || true
systemctl enable vnstat || true
/etc/init.d/vnstat restart || true

# // install stunnel
apt install stunnel4 -y || true
cat > /etc/stunnel/stunnel.conf <<-END
cert = /etc/stunnel/stunnel.pem
client = no
socket = a:SO_REUSEADDR=1
socket = l:TCP_NODELAY=1
socket = r:TCP_NODELAY=1

[dropbear]
accept = 444
connect = 127.0.0.1:110

[ssh-tls]
accept = 777
connect = 127.0.0.1:22
END

openssl genrsa -out key.pem 2048
openssl req -new -x509 -key key.pem -out cert.pem -days 1095 \
-subj "/C=$country/ST=$state/L=$locality/O=$organization/OU=$organizationalunit/CN=$commonname/emailAddress=$email"
cat key.pem cert.pem >> /etc/stunnel/stunnel.pem
sed -i 's/ENABLED=0/ENABLED=1/g' /etc/default/stunnel4 || true
/etc/init.d/stunnel4 restart || true

# banner /etc/issue.net
wget -O /etc/issue.net "https://raw.githubusercontent.com/zakiii20211/NINJA/main/menu/issue.net" || true
echo "Banner /etc/issue.net" >>/etc/ssh/sshd_config
sed -i 's@DROPBEAR_BANNER=""@DROPBEAR_BANNER="/etc/issue.net"@g' /etc/default/dropbear || true

# // download script - MENU
cd /usr/local/bin
for f in mssh delete add-host speedtest restart-service ram info nf mdns status update menu mwarp clear-log clearcache; do
  # map nama file ke nama dekat github
  case $f in
    mssh) url="menu/mssh.sh";;
    delete) url="menu/delete.sh";;
    add-host) url="menu/add-host.sh";;
    speedtest) url="menu/speedtest_cli.py";;
    restart-service) url="menu/restart-service.sh";;
    ram) url="menu/ram.sh";;
    info) url="menu/info.sh";;
    nf) url="menu/nf.sh";;
    mdns) url="menu/mdns.sh";;
    status) url="menu/status.sh";;
    update) url="menu/update.sh";;
    menu) url="menu/menu.sh";;
    mwarp) url="menu/mwarp.sh";;
    clear-log) url="menu/clear-log.sh";;
    clearcache) url="menu/clearcache.sh";;
  esac
  wget -O $f "https://raw.githubusercontent.com/zakiii20211/NINJA/main/$url" || echo "FAILED download $f"
  chmod +x $f || true
  # FIX CRLF - buang ^M supaya tak kena cannot execute lagi
  sed -i 's/\r$//' $f || true
done
cd

rm -f /etc/crontab
touch /etc/crontab
echo "SHELL=/bin/sh" >> /etc/crontab
echo "PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin" >> /etc/crontab
echo "0 */08 * * * root /usr/local/bin/clear-log" >> /etc/crontab
echo "0 */08 * * * root /usr/local/bin/clearcache" >> /etc/crontab
echo "0 8 * * * root /usr/local/bin/delete" >> /etc/crontab
echo "0 0 * * * root /usr/local/bin/delexp" >> /etc/crontab
echo "0 5 * * * root reboot" >> /etc/crontab

cd
apt autoclean -y || true
apt -y remove --purge apache2* bind9* || true
apt autoremove -y || true
history -c
cd
rm -f /root/key.pem
rm -f /root/cert.pem
rm -f /root/ssh-vpn.sh
clear
echo -e "${RED}SSH-VPN INSTALL DONE${NC} "
sleep 2
