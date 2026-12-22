#!/usr/bin/env bash
set -euo pipefail

BOT_DIR="/root/bot-vpn"
SERVICE_FILE="/etc/systemd/system/bot-vpn.service"
BACKUP_DIR="/root/backup-bot-vpn"

mkdir -p "$BOT_DIR/configs" "$BACKUP_DIR"
if [ -f "$BOT_DIR/bot_vpn.db" ]; then
  cp "$BOT_DIR/bot_vpn.db" "$BACKUP_DIR/bot_vpn_backup_$(date +%F_%H%M%S).db"
fi

echo -e "\033[1;32m┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓\033[0m"
echo -e "\033[1;32m┃  ⚡ \033[1;37mNDEZO STORE PANEL INSTALLER\033[1;32m ⚡    ┃\033[0m"
echo -e "\033[1;32m┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛\033[0m"
echo -e "\033[0;32m[1/4] Bot Token Telegram\033[0m"
read -rp "  └─ Masukkan Token : " BOT_TOKEN
echo -e "\033[0;32m[2/4] Admin Telegram ID (pisah koma jika >1)\033[0m"
read -rp "  └─ Masukkan ID      : " ADMIN_RAW
echo -e "\033[0;32m[3/4] Domain VPS\033[0m"
read -rp "  └─ Masukkan Domain  : " DOMAIN_SERVER
echo -e "\033[0;32m[4/4] Kontak Admin WhatsApp\033[0m"
read -rp "  └─ Nomor WA (628xx) : " WA_RAW

if [ -z "$BOT_TOKEN" ] || [ -z "$ADMIN_RAW" ]; then
  echo "Bot Token dan Admin Telegram ID wajib diisi."
  exit 1
fi

ADMIN_LIST=""
IFS=',' read -ra ADDR <<< "$ADMIN_RAW"
for id_item in "${ADDR[@]}"; do
  clean_id="$(echo "$id_item" | tr -d '[:space:]')"
  if [ -n "$clean_id" ]; then
    [ -z "$ADMIN_LIST" ] && ADMIN_LIST="$clean_id" || ADMIN_LIST="$ADMIN_LIST, $clean_id"
  fi
done

ADMIN_WA_NUMBER="$(echo "$WA_RAW" | tr -cd '0-9')"

cat <<PYEOF > "$BOT_DIR/config.py"
BOT_TOKEN = "${BOT_TOKEN}"
ADMIN_IDS = [${ADMIN_LIST}]

ADMIN_WA_NUMBER = "${ADMIN_WA_NUMBER}"

SELLER_MIN_TOPUP = 30000

PRICE_TABLE = {
    "user": {
        15: 5000,
        30: 9000,
    },
    "seller": {
        15: 3000,
        30: 6000,
    },
}

DEFAULT_LIMIT_IP = 2
CUSTOM_IP_PRICE = 2000
DEFAULT_QUOTA = "400"

DB_PATH = "${BOT_DIR}/bot_vpn.db"
DOMAIN_SERVER = "${DOMAIN_SERVER}"
PYEOF

cat <<'PYEOF' > "$BOT_DIR/database.py"
import sqlite3
from config import DB_PATH, DEFAULT_LIMIT_IP, SELLER_MIN_TOPUP


def get_conn():
    return sqlite3.connect(DB_PATH)


def init_db():
    conn = get_conn()
    c = conn.cursor()
    c.execute("""
        CREATE TABLE IF NOT EXISTS users (
            user_id INTEGER PRIMARY KEY,
            username TEXT,
            saldo INTEGER DEFAULT 0,
            role TEXT DEFAULT 'user',
            total_topup INTEGER DEFAULT 0
        )
    """)
    c.execute(f"""
        CREATE TABLE IF NOT EXISTS transactions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER,
            protocol TEXT,
            vpn_user TEXT,
            days INTEGER DEFAULT 30,
            limit_ip INTEGER DEFAULT {DEFAULT_LIMIT_IP},
            price INTEGER,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    """)
    c.execute("""
        CREATE TABLE IF NOT EXISTS configs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT,
            file_name TEXT,
            file_path TEXT,
            note TEXT DEFAULT '',
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    """)
    c.execute("PRAGMA table_info(users)")
    ucols = [r[1] for r in c.fetchall()]
    if "role" not in ucols:
        c.execute("ALTER TABLE users ADD COLUMN role TEXT DEFAULT 'user'")
    if "total_topup" not in ucols:
        c.execute("ALTER TABLE users ADD COLUMN total_topup INTEGER DEFAULT 0")

    c.execute("PRAGMA table_info(transactions)")
    tcols = [r[1] for r in c.fetchall()]
    if "days" not in tcols:
        c.execute("ALTER TABLE transactions ADD COLUMN days INTEGER DEFAULT 30")
    if "limit_ip" not in tcols:
        c.execute(f"ALTER TABLE transactions ADD COLUMN limit_ip INTEGER DEFAULT {DEFAULT_LIMIT_IP}")

    c.execute("PRAGMA table_info(configs)")
    ccols = [r[1] for r in c.fetchall()]
    if "note" not in ccols:
        c.execute("ALTER TABLE configs ADD COLUMN note TEXT DEFAULT ''")

    conn.commit()
    conn.close()


def ensure_user(user_id, username):
    conn = get_conn()
    c = conn.cursor()
    c.execute(
        "INSERT OR IGNORE INTO users (user_id, username, saldo, role, total_topup) VALUES (?, ?, 0, 'user', 0)",
        (user_id, username),
    )
    conn.commit()
    conn.close()


def get_user_info(user_id):
    conn = get_conn()
    c = conn.cursor()
    c.execute("SELECT saldo, role, total_topup FROM users WHERE user_id = ?", (user_id,))
    row = c.fetchone()
    conn.close()
    if not row:
        return 0, "user", 0
    return row[0] or 0, row[1] or "user", row[2] or 0


def get_saldo(user_id):
    s, _, _ = get_user_info(user_id)
    return s


def add_topup_saldo(user_id, amount):
    conn = get_conn()
    c = conn.cursor()
    c.execute("SELECT saldo, total_topup FROM users WHERE user_id = ?", (user_id,))
    row = c.fetchone()
    if not row:
        c.execute(
            "INSERT INTO users (user_id, username, saldo, role, total_topup) VALUES (?, 'user', 0, 'user', 0)",
            (user_id,),
        )
        cs, ct = 0, 0
    else:
        cs, ct = row[0] or 0, row[1] or 0

    ns = cs + amount
    nt = ct + amount if amount > 0 else ct
    nr = "seller" if nt >= SELLER_MIN_TOPUP else "user"
    c.execute(
        "UPDATE users SET saldo = ?, total_topup = ?, role = ? WHERE user_id = ?",
        (ns, nt, nr, user_id),
    )
    conn.commit()
    conn.close()
    return ns, nr, nt


def deduct_saldo(user_id, amount):
    conn = get_conn()
    c = conn.cursor()
    c.execute("UPDATE users SET saldo = saldo - ? WHERE user_id = ?", (amount, user_id))
    conn.commit()
    conn.close()


def record_trx(user_id, protocol, vpn_user, days, limit_ip, price):
    conn = get_conn()
    c = conn.cursor()
    c.execute(
        "INSERT INTO transactions (user_id, protocol, vpn_user, days, limit_ip, price) VALUES (?, ?, ?, ?, ?, ?)",
        (user_id, protocol, vpn_user, days, limit_ip, price),
    )
    conn.commit()
    conn.close()


def add_config_file(title, file_name, file_path, note=""):
    conn = get_conn()
    c = conn.cursor()
    c.execute(
        "INSERT INTO configs (title, file_name, file_path, note) VALUES (?, ?, ?, ?)",
        (title, file_name, file_path, note),
    )
    conn.commit()
    cfg_id = c.lastrowid
    conn.close()
    return cfg_id


def list_configs(limit=20):
    conn = get_conn()
    c = conn.cursor()
    c.execute(
        "SELECT id, title, file_name, file_path, note FROM configs ORDER BY id DESC LIMIT ?",
        (limit,),
    )
    rows = c.fetchall()
    conn.close()
    return rows


def get_config_by_id(cfg_id):
    conn = get_conn()
    c = conn.cursor()
    c.execute(
        "SELECT id, title, file_name, file_path, note FROM configs WHERE id = ?",
        (cfg_id,),
    )
    row = c.fetchone()
    conn.close()
    return row


def delete_config_by_id(cfg_id):
    conn = get_conn()
    c = conn.cursor()
    c.execute("SELECT file_path FROM configs WHERE id = ?", (cfg_id,))
    row = c.fetchone()
    c.execute("DELETE FROM configs WHERE id = ?", (cfg_id,))
    conn.commit()
    conn.close()
    return row[0] if row else None
PYEOF

cat <<'PYEOF' > "$BOT_DIR/vpn_manager.py"
import html
import random
import re
import string
import subprocess
from config import DEFAULT_LIMIT_IP, DEFAULT_QUOTA

SCRIPT_PATHS = {
    "ssh": "/usr/bin/addssh-bot",
    "vmess": "/usr/bin/addws-bot",
    "vless": "/usr/bin/addvless-bot",
    "trojan": "/usr/bin/addtr-bot",
}

ANSI_ESCAPE = re.compile(r"\x1B(?:[@-Z\\-_]|\[[0-?]*[ -/]*[@-~])")


def clean_ansi(text):
    cleaned = ANSI_ESCAPE.sub("", text)
    cleaned = re.sub(r"[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]", "", cleaned)
    return cleaned.strip()


def generate_random_pass(length=8):
    chars = string.ascii_letters + string.digits
    return "".join(random.choice(chars) for _ in range(length))


def create_vpn_account(
    protocol,
    username,
    days=30,
    password=None,
    quota=DEFAULT_QUOTA,
    limit_ip=DEFAULT_LIMIT_IP,
):
    script_path = SCRIPT_PATHS.get(protocol)
    if not script_path:
        return False, f"Protokol tidak dikenali: {protocol}"

    pwd = password or generate_random_pass()
    ip_str = str(limit_ip)
    quota_str = str(quota)
    days_str = str(days)

    try:
        if protocol == "ssh":
            stdin_data = f"{username}\n{pwd}\n{ip_str}\n{quota_str}\n{days_str}\n"
        else:
            stdin_data = f"{username}\n{days_str}\n{quota_str}\n{ip_str}\n"

        proc = subprocess.run(
            [script_path],
            input=stdin_data,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            timeout=45,
        )
        out_clean = clean_ansi(proc.stdout)
        err_clean = clean_ansi(proc.stderr)

        if proc.returncode != 0:
            return False, html.escape(err_clean or out_clean or "Skrip mengembalikan error.")
        if not out_clean:
            return False, "Skrip selesai tanpa output."

        extra_pass = (
            f"\nUsername SSH: <code>{html.escape(username)}</code>"
            f"\nPassword SSH: <code>{html.escape(pwd)}</code>"
            if protocol == "ssh" else ""
        )
        return True, f"<pre>{html.escape(out_clean)}</pre>{extra_pass}"
    except subprocess.TimeoutExpired:
        return False, "Waktu eksekusi habis."
    except FileNotFoundError:
        return False, f"Skrip tidak ditemukan: {script_path}"
    except Exception as e:
        return False, f"Error: {html.escape(str(e))}"
PYEOF

cat <<'PYEOF' > "$BOT_DIR/bot.py"
import logging
import os
import re
import uuid
from telegram import InlineKeyboardButton, InlineKeyboardMarkup, Update
from telegram.ext import (
    ApplicationBuilder,
    CallbackQueryHandler,
    CommandHandler,
    ContextTypes,
    MessageHandler,
    filters,
)
from config import (
    ADMIN_IDS,
    ADMIN_WA_NUMBER,
    BOT_TOKEN,
    CUSTOM_IP_PRICE,
    DEFAULT_LIMIT_IP,
    DEFAULT_QUOTA,
    PRICE_TABLE,
    SELLER_MIN_TOPUP,
)
from database import (
    add_config_file,
    add_topup_saldo,
    deduct_saldo,
    delete_config_by_id,
    ensure_user,
    get_config_by_id,
    get_saldo,
    get_user_info,
    init_db,
    list_configs,
    record_trx,
)
from vpn_manager import create_vpn_account

logging.basicConfig(level=logging.INFO)
CONFIG_STORAGE_DIR = "/root/bot-vpn/configs"


def is_admin(user_id):
    return user_id in ADMIN_IDS


def sanitize_filename(name):
    cleaned = re.sub(r"[^A-Za-z0-9._-]", "_", name or "config.hc")
    return cleaned[:80] or "config.hc"


def get_base_price(role, days):
    return PRICE_TABLE.get(role, PRICE_TABLE["user"]).get(days, 9000)


def calculate_total_price(role, days, limit_ip, is_custom_ip):
    base = get_base_price(role, days)
    if not is_custom_ip:
        return base
    extra_ip = max(0, limit_ip - DEFAULT_LIMIT_IP)
    return base + (extra_ip * CUSTOM_IP_PRICE)


def format_profile_card(user_id, name, saldo, role, total_topup):
    badge = "👑 SELLER" if role == "seller" else "👤 USER"
    kurang = max(0, SELLER_MIN_TOPUP - total_topup)
    progress_line = (
        f"🎯 <b>Ke SELLER</b> : Kurang <b>Rp {kurang:,}</b>\n"
        if role != "seller"
        else "🎯 <b>Ke SELLER</b> : <b>Sudah Aktif!</b>\n"
    )
    return (
        f"┏━━━━━━━━━━━━━━━━━━━━━━┓\n"
        f"┃ ⚡ <b>NDEZO STORE PANEL</b> ⚡ ┃\n"
        f"┗━━━━━━━━━━━━━━━━━━━━━━┛\n"
        f"👋 Halo, <b>{name}</b>!\n"
        f"🆔 <b>ID User</b>   : <code>{user_id}</code>\n"
        f"🏷️ <b>Status</b>    : <b>{badge}</b>\n"
        f"💰 <b>Saldo</b>     : <b>Rp {saldo:,}</b>\n"
        f"📈 <b>Total TopUp</b>: <b>Rp {total_topup:,}</b>\n"
        f"{progress_line}\n"
        f"📌 <b>Ketentuan Layanan:</b>\n"
        f"• Limit IP Default : <b>{DEFAULT_LIMIT_IP} IP</b>\n"
        f"• Kuota Default    : <b>{DEFAULT_QUOTA} GB</b>\n"
        f"• Custom Limit IP  : <b>+Rp {CUSTOM_IP_PRICE:,}/IP</b> (di atas {DEFAULT_LIMIT_IP} IP)\n"
        f"• Promo SELLER     : Top-up ≥ <b>Rp {SELLER_MIN_TOPUP:,}</b> "
        f"(15h: <b>Rp {get_base_price('seller', 15):,}</b> | 30h: <b>Rp {get_base_price('seller', 30):,}</b>)"
    )


def main_menu_keyboard(user_id):
    rows = [
        [
            InlineKeyboardButton("🔐 SSH", callback_data="proto_ssh"),
            InlineKeyboardButton("💠 VMess", callback_data="proto_vmess"),
        ],
        [
            InlineKeyboardButton("🔷 VLESS", callback_data="proto_vless"),
            InlineKeyboardButton("🛡️ Trojan", callback_data="proto_trojan"),
        ],
        [
            InlineKeyboardButton("📁 Config", callback_data="cfg_list"),
            InlineKeyboardButton("💳 Top Up Saldo", callback_data="topup_info"),
        ],
        [InlineKeyboardButton("👛 Cek Saldo", callback_data="cek_saldo")],
    ]
    if is_admin(user_id):
        rows.append([
            InlineKeyboardButton("➕ Add Saldo (Admin)", callback_data="admin_addsaldo"),
            InlineKeyboardButton("📤 Upload Config", callback_data="admin_uploadcfg"),
        ])
    return InlineKeyboardMarkup(rows)


def duration_keyboard(protocol, role):
    p15 = get_base_price(role, 15)
    p30 = get_base_price(role, 30)
    return InlineKeyboardMarkup([
        [InlineKeyboardButton(f"⏱️ 15 Hari — Rp {p15:,}", callback_data=f"dur_{protocol}_15")],
        [InlineKeyboardButton(f"🗓️ 30 Hari — Rp {p30:,}", callback_data=f"dur_{protocol}_30")],
        [InlineKeyboardButton("⬅️ Kembali ke Menu", callback_data="back_main")],
    ])


def ip_mode_keyboard(protocol, days, role):
    base_price = get_base_price(role, days)
    return InlineKeyboardMarkup([
        [InlineKeyboardButton(f"✅ Default ({DEFAULT_LIMIT_IP} IP) — Rp {base_price:,}", callback_data=f"ipdef_{protocol}_{days}")],
        [InlineKeyboardButton(f"⚙️ Custom IP (+Rp {CUSTOM_IP_PRICE:,}/IP tambahan)", callback_data=f"ipcus_{protocol}_{days}")],
        [InlineKeyboardButton("⬅️ Kembali ke Menu", callback_data="back_main")],
    ])


def topup_keyboard(user_id):
    wa_clean = "".join(ch for ch in (ADMIN_WA_NUMBER or "") if ch.isdigit())
    wa_url = (
        f"https://wa.me/{wa_clean}"
        f"?text=Halo%20Admin%2C%20saya%20mau%20topup%20saldo%20VPN.%20ID%20Telegram%3A%20{user_id}"
    )
    return InlineKeyboardMarkup([
        [InlineKeyboardButton("📱 Chat Admin WA", url=wa_url)],
        [InlineKeyboardButton("⬅️ Kembali ke Menu", callback_data="back_main")],
    ])


def config_list_keyboard(user_id):
    rows = []
    for cfg_id, title, file_name, _, _ in list_configs(limit=20):
        label = f"📄 {title or file_name}"
        btn_row = [InlineKeyboardButton(label[:45], callback_data=f"cfg_get_{cfg_id}")]
        if is_admin(user_id):
            btn_row.append(InlineKeyboardButton("🗑️", callback_data=f"cfg_del_{cfg_id}"))
        rows.append(btn_row)
    if is_admin(user_id):
        rows.append([InlineKeyboardButton("📤 Upload Config Baru", callback_data="admin_uploadcfg")])
    rows.append([InlineKeyboardButton("⬅️ Kembali ke Menu", callback_data="back_main")])
    return InlineKeyboardMarkup(rows)


async def start(update: Update, context: ContextTypes.DEFAULT_TYPE):
    context.user_data.pop("pending_order", None)
    context.user_data.pop("admin_state", None)
    context.user_data.pop("target_user_id", None)

    user = update.effective_user
    ensure_user(user.id, user.username or user.first_name)
    saldo, role, total_topup = get_user_info(user.id)

    text = (
        f"{format_profile_card(user.id, user.first_name, saldo, role, total_topup)}\n\n"
        f"👇 <b>Silakan pilih layanan di bawah:</b>"
    )
    await update.message.reply_text(text, reply_markup=main_menu_keyboard(user.id), parse_mode="HTML")


async def button_handler(update: Update, context: ContextTypes.DEFAULT_TYPE):
    query = update.callback_query
    await query.answer()
    user_id = query.from_user.id
    first_name = query.from_user.first_name or "User"
    data = query.data

    if data == "back_main":
        context.user_data.pop("pending_order", None)
        context.user_data.pop("admin_state", None)
        saldo, role, total_topup = get_user_info(user_id)
        text = (
            f"{format_profile_card(user.id if False else user_id, first_name, saldo, role, total_topup)}\n\n"
            f"👇 <b>Silakan pilih layanan di bawah:</b>"
        )
        await query.edit_message_text(text, reply_markup=main_menu_keyboard(user_id), parse_mode="HTML")

    elif data == "cfg_list":
        rows = list_configs(limit=20)
        if not rows:
            text = (
                "📁 <b>DAFTAR FILE CONFIG</b>\n"
                "━━━━━━━━━━━━━━━━━━━━━━\n"
                "Belum ada file config yang tersedia saat ini."
            )
        else:
            text = (
                "📁 <b>DAFTAR FILE CONFIG</b>\n"
                "━━━━━━━━━━━━━━━━━━━━━━\n"
                "Pilih file config di bawah untuk mengunduhnya:"
            )
        await query.edit_message_text(text, reply_markup=config_list_keyboard(user_id), parse_mode="HTML")

    elif data.startswith("cfg_get_"):
        cfg_id = int(data.replace("cfg_get_", ""))
        row = get_config_by_id(cfg_id)
        if not row or not os.path.exists(row[3]):
            await query.edit_message_text(
                "❌ File config tidak ditemukan atau sudah dihapus.",
                reply_markup=config_list_keyboard(user_id),
            )
            return
        _, title, file_name, file_path, note = row
        caption = f"📄 <b>{title or file_name}</b>" + (f"\n{note}" if note else "")
        with open(file_path, "rb") as fh:
            await query.message.reply_document(
                document=fh,
                filename=file_name,
                caption=caption,
                parse_mode="HTML",
            )

    elif data.startswith("cfg_del_"):
        if not is_admin(user_id):
            return
        cfg_id = int(data.replace("cfg_del_", ""))
        file_path = delete_config_by_id(cfg_id)
        if file_path and os.path.exists(file_path):
            try:
                os.remove(file_path)
            except OSError:
                pass
        await query.edit_message_text(
            "🗑️ Config dihapus.",
            reply_markup=config_list_keyboard(user_id),
        )

    elif data == "admin_uploadcfg":
        if not is_admin(user_id):
            await query.edit_message_text("Menu ini khusus admin.", reply_markup=main_menu_keyboard(user_id))
            return
        context.user_data.pop("pending_order", None)
        context.user_data["admin_state"] = "waiting_config_file"
        await query.edit_message_text(
            "📤 <b>UPLOAD FILE CONFIG (ADMIN)</b>\n"
            "━━━━━━━━━━━━━━━━━━━━━━\n"
            "Kirim <b>file config</b> (sebagai Document/File) ke chat ini.\n"
            "Opsional: beri caption <code>Judul | Catatan</code>.",
            parse_mode="HTML",
        )

    elif data == "cek_saldo":
        saldo, role, total_topup = get_user_info(user_id)
        text = (
            f"👛 <b>INFORMASI SALDO &amp; STATUS</b>\n"
            f"━━━━━━━━━━━━━━━━━━━━━━\n"
            f"🆔 <b>ID User</b>   : <code>{user_id}</code>\n"
            f"🏷️ <b>Status</b>    : <b>{role.upper()}</b>\n"
            f"💰 <b>Saldo</b>     : <b>Rp {saldo:,}</b>\n"
            f"📈 <b>Total TopUp</b>: <b>Rp {total_topup:,}</b>"
        )
        if role != "seller":
            kurang = max(0, SELLER_MIN_TOPUP - total_topup)
            text += f"\n🎯 <b>Ke SELLER</b> : Kurang <b>Rp {kurang:,}</b>"
        await query.edit_message_text(text, reply_markup=main_menu_keyboard(user_id), parse_mode="HTML")

    elif data == "topup_info":
        text = (
            f"💳 <b>TOP UP SALDO MANUAL</b>\n"
            f"━━━━━━━━━━━━━━━━━━━━━━\n"
            f"• Status <b>USER</b> (&lt; Rp {SELLER_MIN_TOPUP:,}) :\n"
            f"  15 Hari = <b>Rp {get_base_price('user', 15):,}</b> | "
            f"30 Hari = <b>Rp {get_base_price('user', 30):,}</b>\n"
            f"• Status <b>SELLER</b> (≥ Rp {SELLER_MIN_TOPUP:,}) :\n"
            f"  15 Hari = <b>Rp {get_base_price('seller', 15):,}</b> | "
            f"30 Hari = <b>Rp {get_base_price('seller', 30):,}</b>\n"
            f"• Default: <b>{DEFAULT_LIMIT_IP} IP</b> &amp; <b>{DEFAULT_QUOTA} GB</b>\n"
            f"• Custom IP: <b>+Rp {CUSTOM_IP_PRICE:,} / IP tambahan</b>\n\n"
            f"📩 Kirim bukti transfer beserta ID Kamu: <code>{user_id}</code>\n"
            f"Klik tombol di bawah untuk menghubungi admin WA:"
        )
        await query.edit_message_text(text, reply_markup=topup_keyboard(user_id), parse_mode="HTML")

    elif data == "admin_addsaldo":
        if not is_admin(user_id):
            await query.edit_message_text("Menu ini khusus admin.", reply_markup=main_menu_keyboard(user_id))
            return
        context.user_data.pop("pending_order", None)
        context.user_data["admin_state"] = "waiting_user_id"
        await query.edit_message_text(
            "➕ <b>ADD SALDO MEMBER (ADMIN)</b>\n"
            "━━━━━━━━━━━━━━━━━━━━━━\n"
            "Silakan ketik <b>ID Telegram</b> user tujuan (angka):",
            parse_mode="HTML",
        )

    elif data.startswith("proto_"):
        protocol = data.replace("proto_", "")
        saldo, role, _ = get_user_info(user_id)
        await query.edit_message_text(
            f"🚀 <b>LAYANAN {protocol.upper()}</b>\n"
            f"━━━━━━━━━━━━━━━━━━━━━━\n"
            f"🏷️ Status : <b>{role.upper()}</b>\n"
            f"💰 Saldo  : <b>Rp {saldo:,}</b>\n"
            f"📦 Default: <b>{DEFAULT_LIMIT_IP} IP</b> | <b>{DEFAULT_QUOTA} GB</b>\n\n"
            f"Pilih masa aktif paket:",
            reply_markup=duration_keyboard(protocol, role),
            parse_mode="HTML",
        )

    elif data.startswith("dur_"):
        _, protocol, days_str = data.split("_")
        days = int(days_str)
        saldo, role, _ = get_user_info(user_id)
        base_price = get_base_price(role, days)
        await query.edit_message_text(
            f"⚙️ <b>PENGATURAN LIMIT IP</b>\n"
            f"━━━━━━━━━━━━━━━━━━━━━━\n"
            f"📦 Paket      : <b>{protocol.upper()} — {days} Hari</b>\n"
            f"🏷️ Status     : <b>{role.upper()}</b>\n"
            f"💰 Saldo      : <b>Rp {saldo:,}</b>\n"
            f"💵 Harga Dasar: <b>Rp {base_price:,}</b> ({DEFAULT_LIMIT_IP} IP, {DEFAULT_QUOTA} GB)\n"
            f"➕ Custom IP  : <b>+Rp {CUSTOM_IP_PRICE:,} / IP tambahan</b>\n\n"
            f"Pilih mode Limit IP:",
            reply_markup=ip_mode_keyboard(protocol, days, role),
            parse_mode="HTML",
        )

    elif data.startswith("ipdef_"):
        _, protocol, days_str = data.split("_")
        days = int(days_str)
        saldo, role, _ = get_user_info(user_id)
        total_price = calculate_total_price(role, days, DEFAULT_LIMIT_IP, is_custom_ip=False)
        if saldo < total_price:
            await query.edit_message_text(
                f"❌ <b>Saldo Tidak Cukup</b>\n"
                f"━━━━━━━━━━━━━━━━━━━━━━\n"
                f"📦 Paket: <b>{protocol.upper()} {days} Hari ({DEFAULT_LIMIT_IP} IP)</b>\n"
                f"💵 Harga: <b>Rp {total_price:,}</b>\n"
                f"💰 Saldo: <b>Rp {saldo:,}</b>",
                reply_markup=main_menu_keyboard(user_id),
                parse_mode="HTML",
            )
            return
        context.user_data.pop("admin_state", None)
        context.user_data["pending_order"] = {
            "step": "waiting_username",
            "protocol": protocol,
            "days": days,
            "limit_ip": DEFAULT_LIMIT_IP,
            "is_custom_ip": False,
            "price": total_price,
        }
        await query.edit_message_text(
            f"📝 <b>INPUT USERNAME</b>\n"
            f"━━━━━━━━━━━━━━━━━━━━━━\n"
            f"📦 Paket      : <b>{protocol.upper()} — {days} Hari</b>\n"
            f"🌐 Limit IP   : <b>{DEFAULT_LIMIT_IP} IP</b>\n"
            f"📊 Kuota      : <b>{DEFAULT_QUOTA} GB</b>\n"
            f"💵 Total Bayar: <b>Rp {total_price:,}</b>\n\n"
            f"Ketik <b>username</b> yang diinginkan (huruf/angka tanpa spasi):",
            parse_mode="HTML",
        )

    elif data.startswith("ipcus_"):
        _, protocol, days_str = data.split("_")
        days = int(days_str)
        saldo, role, _ = get_user_info(user_id)
        base_price = get_base_price(role, days)
        context.user_data.pop("admin_state", None)
        context.user_data["pending_order"] = {
            "step": "waiting_ip",
            "protocol": protocol,
            "days": days,
            "role": role,
            "base_price": base_price,
        }
        await query.edit_message_text(
            f"⚙️ <b>CUSTOM LIMIT IP</b>\n"
            f"━━━━━━━━━━━━━━━━━━━━━━\n"
            f"📦 Paket      : <b>{protocol.upper()} — {days} Hari</b>\n"
            f"💵 Harga Dasar: <b>Rp {base_price:,}</b> ({DEFAULT_LIMIT_IP} IP)\n"
            f"➕ Tambahan   : <b>Rp {CUSTOM_IP_PRICE:,} / IP</b> (di atas {DEFAULT_LIMIT_IP} IP)\n"
            f"💰 Saldo Kamu : <b>Rp {saldo:,}</b>\n\n"
            f"Ketik total <b>Limit IP</b> (misal <code>3</code> = +1 IP = +Rp {CUSTOM_IP_PRICE:,}):",
            parse_mode="HTML",
        )


async def handle_document(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user_id = update.effective_user.id
    if not is_admin(user_id):
        return
    if context.user_data.get("admin_state") != "waiting_config_file":
        return

    doc = update.message.document
    if not doc:
        await update.message.reply_text("Kirim file sebagai Document/File.")
        return

    os.makedirs(CONFIG_STORAGE_DIR, exist_ok=True)
    safe_name = sanitize_filename(doc.file_name or "config.hc")
    tg_file = await doc.get_file()
    disk_name = f"{uuid.uuid4().hex[:10]}_{safe_name}"
    file_path = os.path.join(CONFIG_STORAGE_DIR, disk_name)
    await tg_file.download_to_drive(custom_path=file_path)

    caption = (update.message.caption or "").strip()
    if "|" in caption:
        title, note = [part.strip() for part in caption.split("|", 1)]
    else:
        title, note = (caption or safe_name), ""
    cfg_id = add_config_file(title=title or safe_name, file_name=safe_name, file_path=file_path, note=note)
    context.user_data.pop("admin_state", None)

    note_line = f"\nCatatan: <i>{note}</i>" if note else ""
    await update.message.reply_text(
        f"✅ Config tersimpan (ID #{cfg_id}): <b>{title}</b>\n"
        f"File: <code>{safe_name}</code>{note_line}",
        reply_markup=main_menu_keyboard(user_id),
        parse_mode="HTML",
    )


async def handle_text(update: Update, context: ContextTypes.DEFAULT_TYPE):
    user_id = update.effective_user.id
    text_input = update.message.text.strip()

    admin_state = context.user_data.get("admin_state")
    if is_admin(user_id) and admin_state:
        if admin_state == "waiting_config_file":
            await update.message.reply_text("Silakan kirim file config (Document/File), atau tekan /start untuk batal.")
            return
        if admin_state == "waiting_user_id":
            if not text_input.isdigit():
                await update.message.reply_text("ID Telegram harus berupa angka. Masukkan ID user tujuan:")
                return
            context.user_data["target_user_id"] = int(text_input)
            context.user_data["admin_state"] = "waiting_amount"
            await update.message.reply_text(
                f"🎯 Target ID: <code>{text_input}</code>\n"
                f"Ketik <b>nominal saldo</b> yang ingin ditambahkan (angka):",
                parse_mode="HTML",
            )
            return
        if admin_state == "waiting_amount":
            try:
                amount = int(text_input)
                if amount <= 0:
                    await update.message.reply_text("Nominal top-up harus lebih dari 0. Ketik nominal saldo:")
                    return
                target_id = context.user_data.pop("target_user_id")
                context.user_data.pop("admin_state", None)
                ensure_user(target_id, "user")
                new_saldo, new_role, new_topup = add_topup_saldo(target_id, amount)
                await update.message.reply_text(
                    f"✅ <b>SALDO BERHASIL DITAMBAHKAN</b>\n"
                    f"━━━━━━━━━━━━━━━━━━━━━━\n"
                    f"🆔 Target ID  : <code>{target_id}</code>\n"
                    f"➕ Ditambah   : <b>Rp {amount:,}</b>\n"
                    f"🏷️ Status     : <b>{new_role.upper()}</b>\n"
                    f"📈 Total TopUp: <b>Rp {new_topup:,}</b>\n"
                    f"💰 Saldo Akhir: <b>Rp {new_saldo:,}</b>",
                    reply_markup=main_menu_keyboard(user_id),
                    parse_mode="HTML",
                )
            except ValueError:
                await update.message.reply_text("Nominal harus berupa angka bulat.")
            return

    order = context.user_data.get("pending_order")
    if not order:
        return
    step = order.get("step")

    if step == "waiting_ip":
        if not text_input.isdigit() or int(text_input) < 1:
            await update.message.reply_text("Limit IP harus berupa angka minimal 1. Coba lagi:")
            return
        limit_ip = int(text_input)
        protocol = order["protocol"]
        days = order["days"]
        saldo, role, _ = get_user_info(user_id)
        total_price = calculate_total_price(role, days, limit_ip, is_custom_ip=True)
        if saldo < total_price:
            context.user_data.pop("pending_order", None)
            await update.message.reply_text(
                f"❌ <b>Saldo Tidak Cukup</b>\n"
                f"Paket: <b>{protocol.upper()} {days} Hari ({limit_ip} IP)</b>\n"
                f"Total: <b>Rp {total_price:,}</b> | Saldo: <b>Rp {saldo:,}</b>",
                reply_markup=main_menu_keyboard(user_id),
                parse_mode="HTML",
            )
            return
        order["step"] = "waiting_username"
        order["limit_ip"] = limit_ip
        order["is_custom_ip"] = True
        order["price"] = total_price
        context.user_data["pending_order"] = order
        await update.message.reply_text(
            f"📝 <b>INPUT USERNAME</b>\n"
            f"━━━━━━━━━━━━━━━━━━━━━━\n"
            f"📦 Paket      : <b>{protocol.upper()} — {days} Hari</b>\n"
            f"🌐 Limit IP   : <b>{limit_ip} IP</b>\n"
            f"📊 Kuota      : <b>{DEFAULT_QUOTA} GB</b>\n"
            f"💵 Total Bayar: <b>Rp {total_price:,}</b>\n\n"
            f"Ketik <b>username</b> yang diinginkan (huruf/angka tanpa spasi):",
            parse_mode="HTML",
        )
        return

    if step == "waiting_username":
        username = text_input
        if not username.isalnum():
            await update.message.reply_text("Username hanya boleh huruf dan angka tanpa spasi. Coba lagi:")
            return
        protocol = order["protocol"]
        days = order["days"]
        limit_ip = order["limit_ip"]
        is_custom_ip = bool(order.get("is_custom_ip", False))
        saldo, role, _ = get_user_info(user_id)
        price = calculate_total_price(role, days, limit_ip, is_custom_ip=is_custom_ip)
        if saldo < price:
            context.user_data.pop("pending_order", None)
            await update.message.reply_text("Saldo tidak mencukupi.", reply_markup=main_menu_keyboard(user_id))
            return

        wait_msg = await update.message.reply_text(
            f"⏳ Membuat akun <b>{protocol.upper()}</b> ({days} hari, {limit_ip} IP, {DEFAULT_QUOTA} GB)...",
            parse_mode="HTML",
        )
        success, output = create_vpn_account(protocol, username, days=days, limit_ip=limit_ip)
        context.user_data.pop("pending_order", None)

        if success:
            deduct_saldo(user_id, price)
            record_trx(user_id, protocol, username, days, limit_ip, price)
            await wait_msg.edit_text(
                f"✅ <b>PEMBELIAN BERHASIL</b> ({role.upper()} | {days} Hari | {limit_ip} IP | {DEFAULT_QUOTA} GB)\n\n"
                f"{output}\n\n"
                f"💵 Terpotong : <b>Rp {price:,}</b>\n"
                f"💰 Sisa Saldo: <b>Rp {get_saldo(user_id):,}</b>",
                parse_mode="HTML",
            )
        else:
            await wait_msg.edit_text(f"❌ Gagal membuat akun:\n<code>{output}</code>", parse_mode="HTML")


async def addsaldo(update: Update, context: ContextTypes.DEFAULT_TYPE):
    if not is_admin(update.effective_user.id):
        return
    if len(context.args) != 2:
        await update.message.reply_text("Format: /addsaldo <user_id> <nominal>")
        return
    try:
        target_id = int(context.args[0])
        amount = int(context.args[1])
        if amount <= 0:
            await update.message.reply_text("Nominal harus lebih dari 0.")
            return
        ensure_user(target_id, "user")
        new_saldo, new_role, new_topup = add_topup_saldo(target_id, amount)
        await update.message.reply_text(
            f"✅ Saldo <code>{target_id}</code> ditambah <b>Rp {amount:,}</b>.\n"
            f"🏷️ Status: <b>{new_role.upper()}</b> (Total TopUp: Rp {new_topup:,})\n"
            f"💰 Saldo : <b>Rp {new_saldo:,}</b>",
            parse_mode="HTML",
        )
    except ValueError:
        await update.message.reply_text("ID dan nominal harus berupa angka.")


def main():
    os.makedirs(CONFIG_STORAGE_DIR, exist_ok=True)
    init_db()
    app = ApplicationBuilder().token(BOT_TOKEN).build()
    app.add_handler(CommandHandler("start", start))
    app.add_handler(CommandHandler("addsaldo", addsaldo))
    app.add_handler(CallbackQueryHandler(button_handler))
    app.add_handler(MessageHandler(filters.Document.ALL, handle_document))
    app.add_handler(MessageHandler(filters.TEXT & ~filters.COMMAND, handle_text))
    print("Bot seller VPN berjalan...")
    app.run_polling()


if __name__ == "__main__":
    main()
PYEOF

cat <<SVCEOF > "$SERVICE_FILE"
[Unit]
Description=Telegram VPN Seller Bot
After=network.target

[Service]
Type=simple
WorkingDirectory=$BOT_DIR
ExecStart=/usr/bin/python3 $BOT_DIR/bot.py
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
SVCEOF

install_ptb() {
  if /usr/bin/python3 -c "import telegram" 2>/dev/null; then
    return 0
  fi

  echo "Memasang dependensi python-telegram-bot..."
  if ! /usr/bin/python3 -m pip --version >/dev/null 2>&1; then
    apt-get update -qq || true
    apt-get install -y -qq python3-pip || true
  fi

  PIP_FLAGS=""
  if /usr/bin/python3 -m pip install --help 2>/dev/null | grep -q -- "--break-system-packages"; then
    PIP_FLAGS="--break-system-packages"
  fi

  if /usr/bin/python3 -m pip install $PIP_FLAGS -q "python-telegram-bot>=20.0,<22.0"; then
    return 0
  fi

  /usr/bin/python3 -m pip install $PIP_FLAGS --upgrade -q pip || true
  /usr/bin/python3 -m pip install $PIP_FLAGS -q "python-telegram-bot>=20.0,<22.0"
}

install_ptb
/usr/bin/python3 -c "import telegram; print(telegram.__version__)"

python3 -m py_compile "$BOT_DIR/config.py" "$BOT_DIR/database.py" "$BOT_DIR/vpn_manager.py" "$BOT_DIR/bot.py"
systemctl daemon-reload
systemctl enable bot-vpn.service
systemctl restart bot-vpn.service
echo "Instalasi dan update selesai."
