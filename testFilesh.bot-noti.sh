rm -f /root/bot-not.sh
cat > /root/bot-not.sh <<'ENDOFFILE'
#!/bin/bash
# Warna Basic
red='\e[1;31m'      # Merah terang
gr='\e[0;32m'       # Hijau
blue='\e[0;34m'     # Biru gelap
bb='\e[1;34m'       # Biru terang
cy='\033[0;36m'     # Cyan
NC='\e[0m'          # Reset warna
grey='\e[0;90m'     # Kelabu
yell='\e[1;33m'     # Kuning
orange='\e[0;33m'   # Orange/Kuning gelap
purp='\e[0;35m'     # Purple
pink='\e[1;35m'     # Pink/Magenta terang
white='\e[1;37m'    # Putih terang
clear
CONFIG_FILE="/root/bot-not.conf"

load_config() {
    [ ! -f "$CONFIG_FILE" ] && return 1
    source "$CONFIG_FILE"
}

save_config() {
    cat > "$CONFIG_FILE" <<EOF
BOT_TOKEN=$BOT_TOKEN
CHAT_ID=$CHAT_ID
HARI_SAH=$HARI_SAH
EOF
}

send_telegram() {
    load_config || return
    [ -z "$BOT_TOKEN" ] || [ -z "$CHAT_ID" ] && return
    curl -s -X POST "https://api.telegram.org/bot$BOT_TOKEN/sendMessage" \
        -F "chat_id=$CHAT_ID" -F "text=$1" -F "parse_mode=Markdown" > /dev/null
}

scan_users() {
    local FILE="$1"
    [ ! -f "$FILE" ] && return
    grep "^[[:space:]]*###" "$FILE" 2>/dev/null | while read -r line; do
        clean=$(echo "$line" | sed -E 's/^[[:space:]]*###[[:space:]]*//')
        user=$(echo "$clean" | awk '{print $1}')
        exp=$(echo "$clean" | awk '{print $2}')
        [ -n "$user" ] && [ -n "$exp" ] && echo "$user,$exp"
    done
}

check_expiry() {
    load_config || return 1
    TODAY=$(date +%s)
    TODAY_STR=$(date +%Y-%m-%d)
    FILE1="/usr/local/etc/xray/config.json"
    FILE2="/usr/local/etc/xray/none.json"
    FILE3="/usr/local/etc/xray/xhttp.json"
    ALL_TMP=$(mktemp)
    scan_users "$FILE1" >> "$ALL_TMP"
    scan_users "$FILE2" >> "$ALL_TMP"
    scan_users "$FILE3" >> "$ALL_TMP"
    UNIQUE=$(sort "$ALL_TMP" | uniq | grep -v '^$')
    rm -f "$ALL_TMP"
    MSG="⚠️ *PENGGUNA AKAN TAMAT DALAM $HARI_SAH HARI*
📅 Hari ini: $TODAY_STR
\`\`\`
──────────────
   EXP ACC VPN
──────────────
"
    JUMLAH=0
    while IFS=',' read -r u e; do
        [ -z "$u" ] && continue
        EPOCH=$(date -d "$e" +%s 2>/dev/null)
        [ -z "$EPOCH" ] || [ "$EPOCH" -le 0 ] && continue
        HARI=$(( (EPOCH - TODAY) / 86400 ))
        if [ $HARI -ge 0 ] && [ $HARI -le $HARI_SAH ]; then
            MSG+="👤 Nama: $u
📅 Tarikh: $e
⏳ Tamat jam 12:00 tengah malam
🔔 Baki: $HARI hari
──────────────
"
            JUMLAH=$((JUMLAH + 1))
        fi
    done <<< "$UNIQUE"
    if [ $JUMLAH -eq 0 ]; then
        MSG+="✅ Tiada pengguna akan tamat dalam $HARI_SAH hari ini.
──────────────
"
    fi
    MSG+="\`\`\`
👤 Jumlah: *$JUMLAH orang*"
    send_telegram "$MSG"
    echo "✅ Dihantar! Jumlah: $JUMLAH pengguna."
}

menu_set_hari() {
    clear
    echo "================================"
    echo "   SETUP BOT & TETAPAN"
    echo "================================"
    echo ""
    if [ -f "$CONFIG_FILE" ]; then
        load_config
        echo "Tetapan Semasa:"
        echo "Token:  $BOT_TOKEN"
        echo "ChatID: $CHAT_ID"
        echo "Hari:   $HARI_SAH hari"
        echo ""
        read -p "Tukar Bot Token? (kosong = kekal): " NEW_TOKEN
        [ -n "$NEW_TOKEN" ] && BOT_TOKEN="$NEW_TOKEN"
        read -p "Tukar Chat ID? (kosong = kekal): " NEW_CHAT
        [ -n "$NEW_CHAT" ] && CHAT_ID="$NEW_CHAT"
        read -p "Tetapkan hari notifikasi [$HARI_SAH]: " NEW_HARI
        [ -n "$NEW_HARI" ] && HARI_SAH="$NEW_HARI"
    else
        read -p "Masukkan BOT TOKEN: " BOT_TOKEN
        [ -z "$BOT_TOKEN" ] && { echo "Token wajib!"; sleep 2; return; }
        read -p "Masukkan CHAT ID: " CHAT_ID
        [ -z "$CHAT_ID" ] && { echo "Chat ID wajib!"; sleep 2; return; }
        read -p "Hari notifikasi [3]: " HARI_SAH
        [ -z "$HARI_SAH" ] && HARI_SAH=3
    fi
    save_config
    echo ""
    echo "✅ Disimpan! Hari: $HARI_SAH hari"
    sleep 2
}

menu_check() {
    clear
    echo "Memeriksa senarai pengguna..."
    check_expiry
    sleep 2
}

menu_onoff() {
    clear
    echo "================================"
    echo "   NOTIFIKASI AUTO — ON/OFF"
    echo "================================"
    echo ""
    echo "[1] HIDUPKAN — Auto jam 12:00 tengah hari"
    echo "[2] MATIKAN — Hentikan auto"
    echo "[0] Kembali ke Menu Utama"
    echo ""
    read -p "Pilih [0-2]: " PILIH
    case "$PILIH" in
        1)
            (crontab -l 2>/dev/null | grep -v bot-not.sh; echo "0 12 * * * /bin/bash /root/bot-not.sh --check") | crontab -
            echo "✅ DIHIDUPKAN! Setiap hari jam 12:00 tengah hari"
            ;;
        2)
            (crontab -l 2>/dev/null | grep -v bot-not.sh) | crontab -
            echo "❌ DIMATIKAN!"
            ;;
        0) return ;;
        *) echo "Pilihan salah!"; sleep 1 ;;
    esac
    sleep 2
}

show_menu() {
    while true; do
        clear
        echo -e  " ${purp}════════════════════════════${NC}" 
        echo -e  " \033[30;5;47m BOT NOTIFIKASI EXP ACC VPN \033[m"
        echo -e  " ${purp}════════════════════════════${NC}" 
        echo ""
        echo "   [ 1 ] Set Hari & Token bot"
        echo "   [ 2 ] Check & Hantar Sekarang"
        echo "   [ 3 ] On / Off Notifikasi Auto"
        echo "   [ 0 ] Keluar"
        echo ""
        echo -e  " ${purp}════════════════════════════${NC}" 
        read -p "Sila Pilih [0-4]: " PILIHAN
        case "$PILIHAN" in
            1) menu_set_hari ;;
            2) menu_check ;;
            3) menu_onoff ;;
            0) menu "Selamat tinggal!"; exit 0 ;;
            *) echo "Pilihan tidak sah!"; sleep 1 ;;
        esac
    done
}

case "$1" in
    --check) check_expiry ;;
    *) show_menu ;;
esac
ENDOFFILE

chmod +x /root/bot-not.sh
sed -i 's/\r$//' /root/bot-not.sh
bash /root/bot-not.sh
