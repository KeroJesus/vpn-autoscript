#!/bin/bash
# Auto Script - Updated for KeroJesus Repo
# Fixes: Dead links, Old Debian repo, Python syntax

# ==============================================
# رابط المستودع الخاص بك
REPO_URL="https://raw.githubusercontent.com/KeroJesus/vpn-autoscript/refs/heads/main"
# ==============================================

# إعداد المنطقة الزمنية
timedatectl set-timezone Asia/Riyadh

# دالة التثبيت الأساسية
install_require () {
    clear
    echo 'Installing dependencies...'
    {
        # إيقاف الجدران النارية لتجنب مشاكل الاتصال
        systemctl stop firewalld 2>/dev/null
        systemctl disable firewalld 2>/dev/null
        systemctl stop ufw 2>/dev/null
        systemctl disable ufw 2>/dev/null
        
        export DEBIAN_FRONTEND=noninteractive
        apt-get update
        # تثبيت الأدوات الضرورية فقط
        apt-get install -y git wget curl unzip zip tar jq net-tools
        apt-get install -y systemd socat cron build-essential python3
        apt-get install -y openvpn iptables sudo netcat-openbsd httpie neofetch vnstat squid stunnel4 dropbear
        
        # إعداد مجلدات النظام
        mkdir -p /usr/local/bin
        mkdir -p /root/.web
        chmod 777 /root/.web
    } >/dev/null 2>&1
}

# دالة تثبيت وإعداد Squid Proxy
install_squid(){
    clear
    echo 'Configuring Squid Proxy...'
    {
        # إعداد ملف الكونفج
        if [ -f /etc/squid/squid.conf ]; then
            mv /etc/squid/squid.conf /etc/squid/squid.conf.bak
        fi

        # السماح لعنوان IP السيرفر فقط
        SERVER_IP=$(curl -s https://api.ipify.org)
        echo "acl VPN_IPs dst $SERVER_IP" > /etc/squid/squid.conf
        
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

        # تحميل ملفات البايثون من مستودعك الجديد
        # ننسخ نفس الملف لعدة أسماء لأن الوظيفة واحدة (Tunneling)
        wget "${REPO_URL}/socks.py" -O /etc/socks.py
        cp /etc/socks.py /etc/socks-ssh.py
        cp /etc/socks.py /etc/socks-ws-ssh.py
        cp /etc/socks.py /etc/socks-ws-ssl.py
        
        chmod +x /etc/socks*.py

    } >/dev/null 2>&1
}

# دالة إعداد Stunnel (SSL)
install_stunnel() {
    clear
    echo 'Installing SSL/TLS...'
    {
        # تحميل البانر الخاص بك
        wget "${REPO_URL}/banner" -O /etc/banner
        chmod +x /etc/banner
        
        # إنشاء شهادة SSL ذاتية
        openssl req -new -newkey rsa:2048 -days 3650 -nodes -x509 \
            -subj "/C=SA/ST=Riyadh/L=Riyadh/O=VPN/CN=Server" \
            -keyout /etc/stunnel/stunnel.pem \
            -out /etc/stunnel/stunnel.pem

        # إعداد stunnel.conf
        cat <<EOF > /etc/stunnel/stunnel.conf
cert = /etc/stunnel/stunnel.pem
client = no
socket = a:SO_REUSEADDR=1
socket = l:TCP_NODELAY=1
socket = r:TCP_NODELAY=1

[dropbear]
accept = 443
connect = 127.0.0.1:22

[openvpn]
accept = 992
connect = 127.0.0.1:1194
EOF

        sed -i 's/ENABLED=0/ENABLED=1/g' /etc/default/stunnel4
        systemctl restart stunnel4
    } >/dev/null 2>&1
}

# دالة تشغيل الخدمات عند الإقلاع (rc.local)
install_rclocal(){
    clear
    echo 'Finalizing Setup...'
    {
        # إنشاء خدمة rc.local إذا لم تكن موجودة (في الأنظمة الحديثة)
        cat <<EOF > /etc/systemd/system/rc-local.service
[Unit]
Description=/etc/rc.local Compatibility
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
EOF

        # كتابة ملف rc.local
        cat <<EOF > /etc/rc.local
#!/bin/sh -e
# تشغيل منافذ البايثون (تم التعديل لإضافة -p)
screen -dmS socks python3 /etc/socks.py -p 80
screen -dmS socks8000 python3 /etc/socks-ssh.py -p 8000
screen -dmS socks8001 python3 /etc/socks-ws-ssh.py -p 8001
screen -dmS socks8002 python3 /etc/socks-ws-ssl.py -p 8002

# إعادة تشغيل الخدمات
service stunnel4 restart
service squid restart
exit 0
EOF

        chmod +x /etc/rc.local
        systemctl enable rc-local
        systemctl start rc-local
        
        # تشغيل السكربتات حالياً دون ريبوت
        /etc/rc.local
    } >/dev/null 2>&1
}

# ====================================================
# بدء التنفيذ
# ====================================================

echo "========================================"
echo "  Starting Installation from KeroJesus Repo  "
echo "========================================"

install_require
install_squid
install_stunnel
install_rclocal

echo ""
echo "========================================"
echo "  INSTALLATION COMPLETE!  "
echo "========================================"
echo "Please Reboot your VPS now."
echo "Type: reboot"
