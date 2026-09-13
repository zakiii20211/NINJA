#!/bin/bash
# Nama Fail: bot-not.sh
# Notifikasi Telegram — EXP ACC VPN
# Auto minta Token & Chat ID masa pertama kali jalan
# Auto set cron jam 12:00 tengah hari

CONFIG_FILE="/root/bot-not.conf"

# === SETUP PERTAMA KALI — MINTA TOKEN & CHAT ID ===
setup_wizard() {
    clear
    echo "=========================================="
    echo "    🤖 BOT NOTIFIKASI EXP ACC VPN"
    echo "=========================================="
    echo ""
    echo "Sila masukkan maklumat bot Telegram:"
    echo ""

    read -p "🔑 Masukkan BOT TOKEN: " BOT_TOKEN
    [ -z "$BOT_TOKEN" ] && { echo "❌ Token wajib diisi!"; exit 1; }

    read -p "🆔 Masukkan CHAT ID / ID Telegram: " CHAT_ID
    [ -z "$CHAT_ID" ] && { echo "❌ Chat ID wajib diisi!"; exit 1; }

    read -p "⏳ Notifikasi bila baki hari: [default: 3] " HARI_SAH
    [ -z "$HARI_SAH" ] && HARI_SAH=3

    echo ""
    echo "✅ Menyimpan tetapan..."
    cat > "$CONFIG_FILE" <<EOF
BOT_TOKEN=$BOT_TOKEN
CHAT_ID=$CHAT_ID
HARI_SAH=$HARI_SAH
EOF

    echo ""
    echo "✅ Tetapan disimpan di: $CONFIG_FILE"
    echo "🤖 Bot Token: $BOT_TOKEN"
    echo "🆔 Chat ID:   $CHAT_ID"
    echo "⏳ Notifikasi: $HARI_SAH hari sebelum tamat"
    echo ""
    echo "🔄 Menetapkan auto hantar setiap hari jam 12:00 tengah hari..."
    
    # Set cron automatik terus
    (crontab -l 2>/dev/null | grep -v bot-not.sh; echo "0 12 * * * /bin/bash /root/bot-not.sh --check") | crontab -
    
    echo "✅ Cron siap! Notifikasi akan dihantar setiap hari jam 12:00 tengah hari."
    echo ""
    echo "=========================================="
    sleep 3
}

# === MUAT TETAPAN ===
load_config() {
    if [ ! -f "$CONFIG_FILE" ]; then
        clear
        echo "⚠️  PERTAMA KALI JALAN — SILA SETUP BOT:"
        echo ""
        setup_wizard
    fi
    source "$CONFIG_FILE"
}

# === HANTAR MESEJ KE TELEGRAM ===
send_telegram() {
    load_config
    [ -z "$BOT_TOKEN" ] || [ -z "$CHAT_ID" ] && return
    curl -s -X POST "https://api.telegram.org/bot$BOT_TOKEN/sendMessage" \
        -F "chat_id=$CHAT_ID" \
        -F "text=$1" \
        -F "parse_mode=Markdown" > /dev/null
}

# === IMBA SENARAI PENGGUNA ===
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

# === SEMAK TARIKH TAMAT & HANTAR NOTIFIKASI ===
check_expiry() {
    load_config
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
    echo "✅ Notifikasi dihantar! Jumlah: $JUMLAH pengguna."
}

# === MENU UTAMA ===
case "$1" in
    --setup)
        setup_wizard
        ;;
    --check)
        check_expiry
        ;;
    --cron)
        (crontab -l 2>/dev/null | grep -v bot-not.sh; echo "0 12 * * * /bin/bash /root/bot-not.sh --check") | crontab -
        echo "✅ Cron dikemaskini: Setiap hari jam 12:00 tengah hari"
        ;;
    *)
        clear
        echo "=========================================="
        echo "    🤖 BOT NOTIFIKASI EXP ACC VPN"
        echo "=========================================="
        echo ""
        echo " Penggunaan:"
        echo "   bash $0 --setup  → Masukkan Token & Chat ID semula"
        echo "   bash $0 --check  → Hantar notifikasi sekarang"
        echo "   bash $0 --cron   → Set semula automatik jam 12 tengah hari"
        echo ""
        if [ ! -f "$CONFIG_FILE" ]; then
            echo "⚠️  Pertama kali guna — Sila jalankan: bash $0 --setup"
        else
            echo "✅ Sistem sedia! Auto hantar setiap hari jam 12:00 tengah hari."
        fi
        echo "=========================================="
        ;;
esac