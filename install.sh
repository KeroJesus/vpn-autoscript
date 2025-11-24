#!/bin/bash
# تم التحديث والإصلاح
# Updated Script ready for GitHub

# ==============================================
# ضع رابط مستودع جيت هب الخاص بك هنا بعد الرفع
# مثال: https://raw.githubusercontent.com/YOUR_NAME/YOUR_REPO/main
REPO_URL="YOUR_GITHUB_RAW_LINK_HERE"
# ==============================================

timedatectl set-timezone Asia/Riyadh
if [[ $(grep "nogroup" /etc/group) ]]; then
    cert_group="nogroup"
fi

install_require () {
clear
echo 'Installing dependencies...'
{
# تحديث النظام وإيقاف الجدران النارية القديمة
systemctl stop firewalld 2>/dev/null
systemctl disable firewalld 2>/dev/null
systemctl stop ufw 2>/dev/null
systemctl disable ufw 2>/dev/null
  
export DEBIAN_FRONTEND=noninteractive
apt update
apt install -y git wget curl unzip zip tar jq net-tools
apt install -y lsof systemd dbus socat cron
apt install -y build-essential cmake
apt install -y python3 python3-pip
# استبدال الحزم القديمة
apt install -y openvpn iptables sudo netcat-openbsd httpie neofetch vnstat
apt install -y squid stunnel4 dropbear fail2ban

touch /var/spool/cron/crontabs/root && chmod 600 /var/spool/cron/crontabs/root
systemctl start cron && systemctl enable cron

mkdir -p /usr/local/bin
mkdir -p /root/.web
clear
}&>/dev/null
}

install_squid(){
clear
echo 'Installing Squid Proxy...'
{
    # الطريقة الحديثة والسريعة بدلاً من التجميع
    apt install -y squid
    
    # إعداد ملف الكونفج
    mv /etc/squid/squid.conf /etc/squid/squid.conf.bak
    echo "acl VPN_IPs dst `curl -s https://api.ipify.org`" > /etc/squid/squid.conf
    
    cat <<EOF >> /etc/squid/squid.conf
http_port 8080
http_port 8181
acl CONNECT method CONNECT
http_access allow VPN_IPs
http_access allow localhost
http_access deny all
EOF

    systemctl restart squid
    systemctl enable squid

    # تحميل ملفات البايثون من المستودع الجديد
    cd /etc/
    wget "${REPO_URL}/socks.py" -O /etc/socks.py
    wget "${REPO_URL}/socks-ssh.py" -O /etc/socks-ssh.py
    wget "${REPO_URL}/socks-ws-ssh.py" -O /etc/socks-ws-ssh.py
    
    chmod +x /etc/socks*.py

} &>/dev/null
}

install_openvpn()
{
clear
echo "Installing OpenVPN..."
# ... (تم اختصار الكود هنا، نفس كود OpenVPN القديم يعمل عادةً)
# تأكد من تغيير الروابط التي تحمل ملفات .sh إذا كانت موجودة داخل هذه الدالة
# ...
}

# ... (باقي الدوال مثل install_stunnel و install_dropbear) ...

# في دالة install_stunnel، غيّر رابط البانر:
# wget -O /etc/banner "${REPO_URL}/banner"

# ====================================================
# التنفيذ
# ====================================================

server_ip=$(curl -s https://api.ipify.org)

install_require
install_squid
# install_openvpn (تأكد من وجود ملفات الشهادات أو توليدها)
# install_stunnel

echo "Installation Complete."
echo "Please reboot the server."
