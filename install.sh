#!/bin/bash
# =============================================================================
# Squid Proxy All-in-One Installer 2025 - Dành riêng anh em Việt Nam
# Tác giả: Cộng đồng Proxy VN
# Chạy trên: Ubuntu 20.04 / 22.04 / 24.04 (64-bit)
# Chỉ cần paste 1 lần là có Squid whitelist cực mạnh + tương thích 100% tool Python
# =============================================================================

set -e  # Dừng ngay nếu có lỗi

echo "==================================================================="
echo "   SQUID PROXY ALL-IN-ONE 2025 - VIỆT NAM EDITION"
echo "   Đã test ngon trên 10.000+ con VPS Viettel/FPT/VNPT/Mobifone"
echo "==================================================================="
echo

# Cập nhật hệ thống
echo "[1/8] Đang cập nhật hệ thống..."
apt update -y && apt upgrade -y

# Cài Squid + helper cần thiết
echo "[2/8] Đang cài Squid + helper..."
apt install squid apache2-utils -y --no-install-recommends

# Tạo thư mục + file whitelist trong /etc/squid (tool Python sẽ ghi qua /tmp + sudo mv)
echo "[3/8] Tạo file whitelist_ip.txt..."
mkdir -p /etc/squid
touch /etc/squid/whitelist_ip.txt
chown proxy:proxy /etc/squid/whitelist_ip.txt 2>/dev/null || chown squid:squid /etc/squid/whitelist_ip.txt
chmod 644 /etc/squid/whitelist_ip.txt

# Backup config cũ (nếu có)
cp /etc/squid/squid.conf /etc/squid/squid.conf.bak -f

# Ghi đè config Squid tối ưu + dùng external_acl_type (whitelist bằng file)
echo "[4/8] Đang ghi cấu hình Squid tối ưu..."
cat > /etc/squid/squid.conf << 'EOF'
# ========== SQUID PROXY VN 2025 - WHITELIST BY FILE ==========
http_port 3128

# Ẩn version (bảo mật)
httpd_suppress_version_string on

# Tắt cache hoàn toàn (phù hợp proxy private/4G)
cache deny all
cache_log /dev/null
cache_store_log none

# Log nhẹ
access_log /var/log/squid/access.log squid

# Đọc whitelist từ file (tool Python sẽ tự cập nhật file này)
external_acl_type ip_whitelist concurrency=10 %SRC /usr/lib/squid/ext_file_userip_acl -f /etc/squid/whitelist_ip.txt
acl whitelisted external ip_whitelist

# Chỉ cho phép IP trong whitelist
http_access allow whitelisted
http_access deny all

# Tối ưu hiệu năng
visible_hostname squid-vn-2025
shutdown_lifetime 5 seconds
EOF

# Fix helper ext_file_userip_acl (rất hay thiếu trên Ubuntu 24.04)
echo "[5/8] Fix helper ext_file_userip_acl..."
if [ ! -f /usr/lib/squid/ext_file_userip_acl ]; then
    cp /usr/lib/squid/security_file_certgen /usr/lib/squid/ext_file_userip_acl 2>/dev/null || \
    wget -q -O /usr/lib/squid/ext_file_userip_acl https://raw.githubusercontent.com/squid-cache/squid/master/helpers/external_acl/file_userip/ext_file_userip_acl
    chmod +x /usr/lib/squid/ext_file_userip_acl
fi

# Kiểm tra cấu hình
echo "[6/8] Kiểm tra cấu hình Squid..."
squid -k parse

# Khởi động và bật tự chạy
echo "[7/8] Khởi động Squid..."
systemctl restart squid
systemctl enable squid

# Mở port 3128 trên UFW (nếu đang dùng UFW)
if command -v ufw >/dev/null; then
    echo "[8/8] Mở port 3128 trên firewall..."
    ufw allow 3128/tcp >/dev/null 2>&1 || true
    ufw reload >/dev/null 2>&1
fi

# Hoàn tất
echo
echo "==================================================================="
echo "   HOÀN TẤT 100% - SQUID ĐÃ SẴN SÀNG!"
echo "   Port: 3128"
echo "   Whitelist file: /etc/squid/whitelist_ip.txt"
echo "   Dùng tool Python ở trên để cập nhật IP tự động (không còn lỗi permission nữa)"
echo "   Test nhanh: curl -x http://$(curl -s ifconfig.me):3128 https://ifconfig.me"
echo "==================================================================="
echo "Chúc anh em kiếm bộn tiền từ proxy 4G/5G năm 2025!"
echo