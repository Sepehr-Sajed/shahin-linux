#!/usr/bin/env bash
# Shahin Linux build script
# Base: Debian 13 (trixie) | Desktop: LXQt (light) | Installer: Calamares | Tool: live-build
# Languages: English + Farsi | Region: Iran (Asia/Tehran) | Keyboard: US + Persian (Alt+Shift)
# Includes: Persian (Jalali) calendar, Shahin branding, Terms of Service / Privacy Policy page.
# Run on Debian as root:  ./build-shahin-linux.sh [output-dir]
set -euo pipefail

VERSION="1.0"
WORK="${1:-$PWD/shahin-linux-build}"

[[ $EUID -eq 0 ]] || { echo "Please run as root (sudo)."; exit 1; }

echo ">> Installing build tools..."
apt-get update
apt-get install -y live-build debootstrap squashfs-tools xorriso xz-utils

mkdir -p "$WORK" && cd "$WORK"

echo ">> Configuring Shahin Linux..."
lb config \
  --distribution trixie \
  --architectures amd64 \
  --archive-areas "main contrib non-free-firmware" \
  --binary-images iso-hybrid \
  --debian-installer none \
  --chroot-squashfs-compression-type xz \
  --iso-application "Shahin Linux" \
  --iso-publisher "Shahin Linux" \
  --iso-volume "SHAHIN_${VERSION}" \
  --bootappend-live "boot=live components quiet splash hostname=shahin username=shahin locales=en_US.UTF-8 timezone=Asia/Tehran utc=no keyboard-layouts=us,ir keyboard-options=grp:alt_shift_toggle"

# ---- Required packages (the build fails if one of these is missing) ----
mkdir -p config/package-lists
cat > config/package-lists/shahin.list.chroot <<'PKGS'
# Desktop (LXQt)
lxqt-core
pcmanfm-qt
qterminal
lightdm
lightdm-gtk-greeter
# Installer (Calamares) and bootloaders it needs
calamares
calamares-settings-debian
grub2-common
grub-common
grub-pc-bin
grub-efi-amd64-bin
grub-efi-amd64-signed
shim-signed
efibootmgr
os-prober
dosfstools
e2fsprogs
rsync
# Language support
locales
fonts-noto-core
fonts-dejavu
# Core apps and system
firefox-esr
network-manager
sudo
pipewire-audio
firmware-linux
firmware-misc-nonfree
librsvg2-bin
python3
python3-pyqt6
# Tools
git
curl
wget
htop
vim
fastfetch
PKGS

# ---- Hook 0050: optional packages (a missing one is skipped, not fatal) ----
mkdir -p config/hooks/normal
cat > config/hooks/normal/0050-shahin-optional.hook.chroot <<'HOOK'
#!/bin/sh
export DEBIAN_FRONTEND=noninteractive
OPT="lxqt-archiver lximage-qt qpdfview screengrab featherpad pavucontrol-qt nm-tray \
 gnumeric abiword mpv \
 fonts-vazirmatn firefox-esr-l10n-fa \
 ufw wireguard-tools openvpn network-manager-openvpn torbrowser-launcher \
 timeshift zram-tools unattended-upgrades \
 open-vm-tools open-vm-tools-desktop \
 blueman cups system-config-printer flatpak synaptic \
 firmware-iwlwifi firmware-realtek firmware-atheros firmware-brcm80211"
apt-get update || true
apt-get install -y $OPT || {
  for p in $OPT; do
    apt-get install -y "$p" || echo "WARNING: optional package skipped: $p"
  done
}
exit 0
HOOK

# ---- Hook 0100: branding, logo, wallpaper ----
cat > config/hooks/normal/0100-shahin-branding.hook.chroot <<'HOOK'
#!/bin/sh
set -e
mkdir -p /usr/share/shahin/branding /usr/share/backgrounds/shahin

cat > /usr/share/shahin/branding/shahin-logo.svg <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#0E2747"/>
      <stop offset="1" stop-color="#1B9AAA"/>
    </linearGradient>
  </defs>
  <circle cx="256" cy="256" r="244" fill="url(#bg)"/>
  <circle cx="256" cy="256" r="244" fill="none" stroke="#F2B632" stroke-width="8"/>
  <path fill="#FFFFFF" d="M140 412 L152 300 L168 232 L214 184 L286 150 L352 160 L368 182 L350 196 L340 252 L330 300 L346 412 Z"/>
  <path fill="#F2B632" d="M352 160 L392 182 L400 224 L384 270 L376 244 L350 232 L340 200 L368 182 Z"/>
  <path fill="#1B6F8E" d="M152 380 L226 340 L214 372 L158 402 Z"/>
  <path fill="#1B6F8E" d="M158 330 L236 296 L224 328 L164 358 Z" opacity="0.75"/>
  <path fill="#1B6F8E" d="M170 280 L244 252 L232 282 L174 304 Z" opacity="0.5"/>
  <path fill="#0E2747" d="M262 196 L350 176 L338 204 L296 214 Z"/>
  <circle cx="314" cy="226" r="14" fill="#F2B632"/>
  <circle cx="316" cy="226" r="7" fill="#0E2747"/>
  <path fill="#0E2747" d="M300 246 L326 250 L312 304 L286 340 L290 292 Z"/>
</svg>
SVG

B=/usr/share/shahin/branding
rsvg-convert -w 512 -h 512 $B/shahin-logo.svg -o $B/shahin-logo-512.png
rsvg-convert -w 128 -h 128 $B/shahin-logo.svg -o $B/shahin-logo-128.png
rsvg-convert -w 64 -h 64 $B/shahin-logo.svg -o $B/shahin-logo-64.png

# Wallpaper: gradient with the falcon logo in the centre
BODY=$(sed '1d;$d' $B/shahin-logo.svg)
cat > /tmp/wallpaper.svg <<WALLEOF
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1920 1080" width="1920" height="1080">
  <defs>
    <linearGradient id="wg" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#0A1B33"/>
      <stop offset="1" stop-color="#145D6B"/>
    </linearGradient>
  </defs>
  <rect width="1920" height="1080" fill="url(#wg)"/>
  <g transform="translate(781,361) scale(0.7)">
$BODY
  </g>
</svg>
WALLEOF
rsvg-convert -w 1920 -h 1080 /tmp/wallpaper.svg -o /usr/share/backgrounds/shahin/wallpaper.png
rm -f /tmp/wallpaper.svg

# Desktop wallpaper defaults (LXQt file manager draws the desktop)
for D in /etc/skel/.config/pcmanfm-qt/lxqt /etc/xdg/pcmanfm-qt/lxqt; do
  mkdir -p "$D"
  cat > "$D/settings.conf" <<'EOF'
[Desktop]
Wallpaper=/usr/share/backgrounds/shahin/wallpaper.png
WallpaperMode=zoom
EOF
done

# Fallback: apply the wallpaper once at first login with pcmanfm-qt's own command
cat > /usr/local/bin/shahin-set-wallpaper <<'EOF'
#!/bin/sh
STAMP="$HOME/.config/shahin-wallpaper-set"
[ -e "$STAMP" ] && exit 0
sleep 5
pcmanfm-qt --profile=lxqt --set-wallpaper=/usr/share/backgrounds/shahin/wallpaper.png --wallpaper-mode=zoom
mkdir -p "$HOME/.config"
touch "$STAMP"
EOF
chmod +x /usr/local/bin/shahin-set-wallpaper
mkdir -p /etc/xdg/autostart
cat > /etc/xdg/autostart/shahin-wallpaper.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Shahin wallpaper
Exec=/usr/local/bin/shahin-set-wallpaper
Terminal=false
NoDisplay=true
EOF

# Login screen
mkdir -p /etc/lightdm
cat > /etc/lightdm/lightdm-gtk-greeter.conf <<'EOF'
[greeter]
background=/usr/share/backgrounds/shahin/wallpaper.png
default-user-image=/usr/share/shahin/branding/shahin-logo-128.png
indicators=~host;~spacer;~clock;~spacer;~layout;~session;~a11y;~power
EOF

# OS identity
cat > /usr/lib/os-release <<'EOF'
PRETTY_NAME="Shahin Linux 1.0"
NAME="Shahin Linux"
VERSION_ID="1.0"
VERSION="1.0"
ID=shahin
ID_LIKE=debian
HOME_URL="https://example.com/shahin"
LOGO=shahin-logo
EOF
printf '%s\n' 'Shahin Linux 1.0 \n \l' > /etc/issue
printf '%s\n' "Welcome to Shahin Linux." \
  "By installing it you agree to Shahin's Terms of Service and Privacy Policy." > /etc/motd
HOOK

# ---- Hook 0200: Persian support (locale, timezone, keyboard, Jalali calendar) ----
cat > config/hooks/normal/0200-shahin-persian.hook.chroot <<'HOOK'
#!/bin/sh
set -e

# Locales: English + Farsi (Iran)
sed -i 's/^# *\(en_US.UTF-8 UTF-8\)/\1/; s/^# *\(fa_IR UTF-8\)/\1/' /etc/locale.gen
locale-gen
echo 'LANG=en_US.UTF-8' > /etc/default/locale

# Timezone: Tehran
echo "Asia/Tehran" > /etc/timezone
ln -sf /usr/share/zoneinfo/Asia/Tehran /etc/localtime

# Keyboard: US + Persian, Alt+Shift to switch
cat > /etc/default/keyboard <<'EOF'
XKBMODEL="pc105"
XKBLAYOUT="us,ir"
XKBVARIANT=","
XKBOPTIONS="grp:alt_shift_toggle"
BACKSPACE="guess"
EOF

# Persian (Jalali) calendar: window + tray icon showing today's day number
cat > /usr/local/bin/shahin-calendar <<'APPEOF'
#!/usr/bin/env python3
"""Shahin Calendar: Persian (Jalali) calendar window plus a tray icon showing today's day."""
import sys
import time
import datetime

MONTHS = ["فروردین", "اردیبهشت", "خرداد", "تیر", "مرداد", "شهریور",
          "مهر", "آبان", "آذر", "دی", "بهمن", "اسفند"]
DAYS = ["شنبه", "یکشنبه", "دوشنبه", "سه\u200cشنبه", "چهارشنبه", "پنج\u200cشنبه", "جمعه"]
DAYS_SHORT = ["ش", "ی", "د", "س", "چ", "پ", "ج"]
DIGITS = str.maketrans("0123456789", "۰۱۲۳۴۵۶۷۸۹")


def fa(n):
    return str(n).translate(DIGITS)


def g2j(d):
    """Gregorian date -> (year, month, day) in the Jalali calendar."""
    gy, gm, gd = d.year, d.month, d.day
    cum = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334]
    if gy > 1600:
        jy = 979
        gy -= 1600
    else:
        jy = 0
        gy -= 621
    gy2 = gy + 1 if gm > 2 else gy
    days = (365 * gy + (gy2 + 3) // 4 - (gy2 + 99) // 100 + (gy2 + 399) // 400
            - 80 + gd + cum[gm - 1])
    jy += 33 * (days // 12053)
    days %= 12053
    jy += 4 * (days // 1461)
    days %= 1461
    if days > 365:
        jy += (days - 1) // 365
        days = (days - 1) % 365
    if days < 186:
        jm = 1 + days // 31
        jd = 1 + days % 31
    else:
        jm = 7 + (days - 186) // 30
        jd = 1 + (days - 186) % 30
    return jy, jm, jd


def weekday_index(d):
    """0 = Saturday ... 6 = Friday."""
    return (d.weekday() + 2) % 7


def first_of_month(d):
    return d - datetime.timedelta(days=g2j(d)[2] - 1)


def month_length(first):
    jm = g2j(first)[1]
    n = 0
    d = first
    while g2j(d)[1] == jm:
        n += 1
        d += datetime.timedelta(days=1)
    return n


def next_month(first):
    return first + datetime.timedelta(days=month_length(first))


def prev_month(first):
    return first_of_month(first - datetime.timedelta(days=1))


def full_text(d):
    jy, jm, jd = g2j(d)
    return "%s %s %s %s" % (DAYS[weekday_index(d)], fa(jd), MONTHS[jm - 1], fa(jy))


def run_gui(tray_mode):
    from PyQt6.QtWidgets import (QApplication, QWidget, QVBoxLayout, QHBoxLayout,
                                 QGridLayout, QLabel, QPushButton, QSystemTrayIcon, QMenu)
    from PyQt6.QtGui import QIcon, QPixmap, QPainter, QColor, QFont
    from PyQt6.QtCore import Qt, QTimer

    app = QApplication(sys.argv)
    app.setApplicationName("Shahin Calendar")
    app.setQuitOnLastWindowClosed(not tray_mode)
    base = QFont()
    base.setFamilies(["Vazirmatn", "Noto Sans Arabic", "DejaVu Sans"])
    base.setPointSize(11)
    app.setFont(base)

    class CalWindow(QWidget):
        def __init__(self):
            super().__init__()
            self.setWindowTitle("تقویم شاهین")
            self.setLayoutDirection(Qt.LayoutDirection.RightToLeft)
            self.view = first_of_month(datetime.date.today())
            root = QVBoxLayout(self)
            top = QHBoxLayout()
            prev_b, next_b = QPushButton("▶"), QPushButton("◀")
            today_b = QPushButton("امروز")
            self.title = QLabel()
            self.title.setAlignment(Qt.AlignmentFlag.AlignCenter)
            tf = QFont(base)
            tf.setPointSize(14)
            tf.setBold(True)
            self.title.setFont(tf)
            prev_b.clicked.connect(lambda: self.go(prev_month(self.view)))
            next_b.clicked.connect(lambda: self.go(next_month(self.view)))
            today_b.clicked.connect(lambda: self.go(first_of_month(datetime.date.today())))
            top.addWidget(prev_b)
            top.addWidget(self.title, 1)
            top.addWidget(next_b)
            root.addLayout(top)
            self.grid = QGridLayout()
            root.addLayout(self.grid)
            self.footer = QLabel()
            self.footer.setAlignment(Qt.AlignmentFlag.AlignCenter)
            root.addWidget(self.footer)
            root.addWidget(today_b)
            self.render()

        def go(self, first):
            self.view = first
            self.render()

        def render(self):
            while self.grid.count():
                w = self.grid.takeAt(0).widget()
                if w:
                    w.deleteLater()
            jy, jm, _ = g2j(self.view)
            self.title.setText("%s %s" % (MONTHS[jm - 1], fa(jy)))
            for i, name in enumerate(DAYS_SHORT):
                lab = QLabel(name)
                lab.setAlignment(Qt.AlignmentFlag.AlignCenter)
                col = "#C0392B" if i == 6 else "#0E2747"
                lab.setStyleSheet("font-weight:bold;color:%s;" % col)
                self.grid.addWidget(lab, 0, i)
            today = datetime.date.today()
            row, col = 1, weekday_index(self.view)
            for n in range(month_length(self.view)):
                d = self.view + datetime.timedelta(days=n)
                lab = QLabel(fa(n + 1))
                lab.setAlignment(Qt.AlignmentFlag.AlignCenter)
                lab.setFixedSize(44, 38)
                lab.setToolTip(d.strftime("%Y-%m-%d"))
                style = "border-radius:8px;"
                if col == 6:
                    style += "color:#C0392B;"
                if d == today:
                    style += "background:#F2B632;color:#0E2747;font-weight:bold;"
                lab.setStyleSheet(style)
                self.grid.addWidget(lab, row, col)
                col += 1
                if col == 7:
                    col, row = 0, row + 1
            self.footer.setText("امروز: %s  (\u2066%s\u2069)" % (full_text(today), today.isoformat()))

    def day_icon(text):
        pm = QPixmap(64, 64)
        pm.fill(Qt.GlobalColor.transparent)
        p = QPainter(pm)
        p.setRenderHint(QPainter.RenderHint.Antialiasing)
        p.setBrush(QColor("#F2B632"))
        p.setPen(Qt.PenStyle.NoPen)
        p.drawRoundedRect(2, 2, 60, 60, 12, 12)
        f = QFont(base)
        f.setBold(True)
        f.setPixelSize(40 if len(text) == 1 else 34)
        p.setFont(f)
        p.setPen(QColor("#0E2747"))
        p.drawText(pm.rect(), Qt.AlignmentFlag.AlignCenter, text)
        p.end()
        return QIcon(pm)

    win = CalWindow()
    if not tray_mode:
        win.show()
        return app.exec()

    for _ in range(30):  # the panel may still be starting
        if QSystemTrayIcon.isSystemTrayAvailable():
            break
        time.sleep(1)
    else:
        return 0

    tray = QSystemTrayIcon()
    state = {"day": None}

    def refresh():
        today = datetime.date.today()
        if state["day"] != today:
            state["day"] = today
            tray.setIcon(day_icon(fa(g2j(today)[2])))
            tray.setToolTip(full_text(today))
            win.go(first_of_month(today))

    def toggle(reason):
        if reason in (QSystemTrayIcon.ActivationReason.Trigger,
                      QSystemTrayIcon.ActivationReason.DoubleClick):
            if win.isVisible():
                win.hide()
            else:
                win.go(first_of_month(datetime.date.today()))
                win.show()
                win.raise_()
                win.activateWindow()

    menu = QMenu()
    menu.addAction("باز کردن تقویم", lambda: toggle(QSystemTrayIcon.ActivationReason.Trigger))
    menu.addAction("خروج", app.quit)
    tray.setContextMenu(menu)
    tray.activated.connect(toggle)
    refresh()
    tray.show()
    timer = QTimer()
    timer.timeout.connect(refresh)
    timer.start(30000)
    return app.exec()


def main():
    args = sys.argv[1:]
    if "--date" in args:
        print(full_text(datetime.date.today()))
        return 0
    return run_gui("--tray" in args)


if __name__ == "__main__":
    sys.exit(main())
APPEOF
chmod +x /usr/local/bin/shahin-calendar

cat > /usr/share/applications/shahin-calendar.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Persian Calendar
Name[fa]=تقویم شاهین
Comment=Jalali (Solar Hijri) calendar
Icon=x-office-calendar
Exec=/usr/local/bin/shahin-calendar
Terminal=false
Categories=Utility;Office;
EOF

mkdir -p /etc/xdg/autostart
cat > /etc/xdg/autostart/shahin-calendar.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Shahin Calendar (tray)
Exec=/usr/local/bin/shahin-calendar --tray
Terminal=false
X-LXQt-Need-Tray=true
EOF

# Network tray icon, if the package did not ship its own autostart entry
if [ -x /usr/bin/nm-tray ] && [ ! -e /etc/xdg/autostart/nm-tray-autostart.desktop ] && [ ! -e /etc/xdg/autostart/nm-tray.desktop ]; then
  cat > /etc/xdg/autostart/nm-tray.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Network
Exec=nm-tray
Terminal=false
EOF
fi
HOOK

# ---- Hook 0300: Calamares installer (branding + Terms of Service page) ----
cat > config/hooks/normal/0300-shahin-calamares.hook.chroot <<'HOOK'
#!/bin/sh
set -e
mkdir -p /etc/calamares/modules /usr/share/shahin/legal

# Default region: Iran
cat > /etc/calamares/modules/locale.conf <<'EOF'
---
region: "Asia"
zone: "Tehran"
localeGenPath: "/etc/locale.gen"
EOF

# Legal documents shown in the installer
cat > /usr/share/shahin/legal/terms-of-service.html <<'EOF'
<!DOCTYPE html>
<html><head><meta charset="utf-8"><title>Shahin Linux Terms of Service</title>
<style>body{font-family:sans-serif;max-width:760px;margin:2em auto;padding:0 1em;line-height:1.6}h1{color:#0E2747}</style></head>
<body>
<h1>Shahin Linux — Terms of Service</h1>
<p dir="rtl" lang="fa"><b>با نصب این سیستم‌عامل، شرایط استفاده از خدمات و سیاست حریم خصوصی شاهین را می‌پذیرید.</b></p>
<p><b>By installing or using Shahin Linux, you agree to these Terms of Service and to the Shahin Privacy Policy.</b> If you do not agree, do not install or use the software.</p>
<h2>1. Who we are</h2>
<p>Shahin Linux (the "Software") is provided by Shahin ("we", "us"), a subsidiary of Shahin Company.</p>
<h2>2. Open-source software</h2>
<p>The Software is a collection of many open-source programs, each under its own license (for example the GNU GPL). Nothing in these Terms limits the rights those licenses give you. The name "Shahin", the Shahin logo and the Shahin branding belong to us and may not be used to promote other products without our permission.</p>
<h2>3. Your use</h2>
<p>You are responsible for using the Software lawfully and for following the laws that apply to you. Do not use it to harm others or their systems.</p>
<h2>4. No warranty</h2>
<p>The Software is provided "as is", without warranty of any kind, express or implied, including fitness for a particular purpose. Back up your data before installing; installation can erase disks you select.</p>
<h2>5. Limitation of liability</h2>
<p>To the extent permitted by law, we are not liable for any loss of data, profit or any indirect damage arising from the use of the Software.</p>
<h2>6. Third-party services</h2>
<p>The Software can connect to third-party services (such as Debian update servers, Mozilla Firefox and the Tor network). Those services have their own terms and privacy policies.</p>
<h2>7. Changes</h2>
<p>We may update these Terms. Continued use of the Software after an update means you accept the new Terms.</p>
<h2>8. Contact</h2>
<p>[contact email]</p>
</body></html>
EOF

cat > /usr/share/shahin/legal/privacy-policy.html <<'EOF'
<!DOCTYPE html>
<html><head><meta charset="utf-8"><title>Shahin Linux Privacy Policy</title>
<style>body{font-family:sans-serif;max-width:760px;margin:2em auto;padding:0 1em;line-height:1.6}h1{color:#0E2747}</style></head>
<body>
<h1>Shahin Linux — Privacy Policy</h1>
<p dir="rtl" lang="fa"><b>با نصب این سیستم‌عامل، سیاست حریم خصوصی و شرایط استفاده از خدمات شاهین را می‌پذیرید.</b></p>
<p><b>By installing or using Shahin Linux, you agree to this Privacy Policy and to the Shahin Terms of Service.</b></p>
<h2>1. Summary</h2>
<p>Shahin Linux does not include telemetry from Shahin, and we do not collect personal data from your computer.</p>
<h2>2. Your data stays on your device</h2>
<p>Information you enter during installation (such as your name, username, password, language and time zone) and all files you create are stored only on your computer.</p>
<h2>3. Connections the system makes</h2>
<p>When you are online, the system may contact: Debian servers to check for and download updates, time servers to set the clock, and a connectivity-check server used by NetworkManager. These servers can see your IP address, as with any internet connection.</p>
<h2>4. Third-party software</h2>
<p>Programs included in the Software, such as Firefox and Tor Browser, have their own privacy policies and settings. Please review them.</p>
<h2>5. Changes</h2>
<p>We may update this policy. The latest version applies to you when you update the Software.</p>
<h2>6. Contact</h2>
<p>[contact email]</p>
</body></html>
EOF

# Calamares page that requires accepting both documents
cat > /etc/calamares/modules/license.conf <<'EOF'
---
entries:
  - id: shahin-terms
    name: "Shahin Linux Terms of Service"
    vendor: "Shahin"
    type: "package"
    url: "file:///usr/share/shahin/legal/terms-of-service.html"
    required: true
  - id: shahin-privacy
    name: "Shahin Linux Privacy Policy"
    vendor: "Shahin"
    type: "package"
    url: "file:///usr/share/shahin/legal/privacy-policy.html"
    required: true
EOF

# Copy the stock branding, rename it and apply the Shahin logo and colours
BR_DESC=$(find /etc/calamares /usr/share/calamares -name branding.desc 2>/dev/null | head -n1 || true)
if [ -n "$BR_DESC" ]; then
  SRC=$(dirname "$BR_DESC")
  DST="$(dirname "$SRC")/shahin"
  rm -rf "$DST"
  cp -r "$SRC" "$DST"
  cp /usr/share/shahin/branding/shahin-logo-512.png "$DST/shahin-logo.png"
  F="$DST/branding.desc"
  sed -i 's/^componentName:.*/componentName: shahin/' "$F"
  sed -i 's/Debian GNU\/Linux/Shahin Linux/g; s/Debian/Shahin Linux/g' "$F"
  sed -i 's/^\( *bootloaderEntryName:\).*/\1 Shahin/' "$F"
  sed -i 's/^\( *productLogo:\).*/\1 "shahin-logo.png"/; s/^\( *productIcon:\).*/\1 "shahin-logo.png"/; s/^\( *productWelcome:\).*/\1 "shahin-logo.png"/' "$F"
  sed -i 's/^\( *SidebarBackground:\).*/\1 "#0E2747"/; s/^\( *SidebarText:\).*/\1 "#FFFFFF"/; s/^\( *SidebarTextSelect:\).*/\1 "#F2B632"/' "$F"
  find "$DST" -name '*.qml' -exec sed -i 's/Debian/Shahin Linux/g' {} +
else
  echo "WARNING: Calamares branding.desc not found; installer will keep default branding"
fi

SET=/etc/calamares/settings.conf
if [ -f "$SET" ]; then
  sed -i 's/^branding:.*/branding: shahin/' "$SET"
  if find /usr -name 'libcalamares_viewmodule_license*' 2>/dev/null | grep -q . ; then
    if ! grep -q '^ *- license' "$SET"; then
      sed -i '0,/^\( *\)- welcome *$/s//\1- welcome\n\1- license/' "$SET"
    fi
  else
    echo "WARNING: Calamares license module not found; the Terms page will not appear"
  fi
  grep -q '^ *- license' "$SET" || echo "WARNING: license page was not added to Calamares settings.conf"
else
  echo "WARNING: /etc/calamares/settings.conf not found"
fi

# Offline bootloader helper. The stock Debian helper runs "apt-get install grub-*"
# inside the new system, which needs internet and can hang. GRUB is already in the image.
mkdir -p /usr/share/shahin
cat > /usr/share/shahin/bootloader-config <<'EOF'
#!/bin/bash
CHROOT=$(mount | grep proc | grep calamares | awk '{print $3}' | sed -e "s#/proc##g")
echo "Shahin bootloader-config: GRUB is already part of the image (offline)."
if [ -n "$CHROOT" ] && [ -d "$CHROOT" ]; then
  timeout 120 chroot "$CHROOT" /usr/sbin/update-grub || echo "update-grub skipped"
fi
exit 0
EOF
chmod +x /usr/share/shahin/bootloader-config
FOUND=0
for H in $(find /usr -type f \( -name 'calamares-bootloader-config' -o -name 'bootloader-config' \) 2>/dev/null); do
  if [ "$H" != /usr/share/shahin/bootloader-config ]; then
    cp -f /usr/share/shahin/bootloader-config "$H"
    chmod +x "$H"
    echo "Replaced bootloader helper: $H"
    FOUND=1
  fi
done
[ "$FOUND" = 1 ] || echo "WARNING: Debian bootloader helper not found; the installer may try to download GRUB"

# Installer launcher (desktop + menu)
mkdir -p /etc/skel/Desktop
cat > /usr/share/applications/install-debian.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Install Shahin Linux
Comment=By installing you agree to the Terms of Service and Privacy Policy
Icon=/usr/share/shahin/branding/shahin-logo-64.png
Exec=sudo -E calamares
Terminal=false
Categories=System;
EOF
cp /usr/share/applications/install-debian.desktop /etc/skel/Desktop/install-debian.desktop
chmod +x /etc/skel/Desktop/install-debian.desktop
rm -f /usr/share/applications/install-shahin.desktop /etc/skel/Desktop/install-shahin.desktop
HOOK

# ---- Hook 0400: system defaults (display manager, memory, firewall, first boot) ----
cat > config/hooks/normal/0400-shahin-system.hook.chroot <<'HOOK'
#!/bin/sh

# Use LightDM as the login manager
if [ -x /usr/sbin/lightdm ]; then
  echo /usr/sbin/lightdm > /etc/X11/default-display-manager
  systemctl disable sddm 2>/dev/null || true
  systemctl enable --force lightdm 2>/dev/null || true
fi

# zram: compressed swap in RAM, helps low-memory PCs
if [ -f /etc/default/zramswap ]; then
  sed -i 's/^#\? *ALGO=.*/ALGO=zstd/; s/^#\? *PERCENT=.*/PERCENT=50/' /etc/default/zramswap
  systemctl enable zramswap.service 2>/dev/null || true
fi

# Firewall on by default
if [ -f /etc/ufw/ufw.conf ]; then
  sed -i 's/^ENABLED=.*/ENABLED=yes/' /etc/ufw/ufw.conf
  systemctl enable ufw.service 2>/dev/null || true
fi

# Automatic security updates
cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF

# First boot of the INSTALLED system: make sure English+Farsi / Iran defaults stick
cat > /usr/local/sbin/shahin-firstboot.sh <<'EOF'
#!/bin/sh
STAMP=/var/lib/shahin-firstboot.done
[ -e "$STAMP" ] && exit 0
sed -i 's/^# *\(en_US.UTF-8 UTF-8\)/\1/; s/^# *\(fa_IR UTF-8\)/\1/' /etc/locale.gen
locale-gen
cat > /etc/default/keyboard <<'KB'
XKBMODEL="pc105"
XKBLAYOUT="us,ir"
XKBVARIANT=","
XKBOPTIONS="grp:alt_shift_toggle"
BACKSPACE="guess"
KB
echo "Asia/Tehran" > /etc/timezone
ln -sf /usr/share/zoneinfo/Asia/Tehran /etc/localtime
# Hardware clock in local time (as Windows and VMware do), so the time is not shifted
printf '0.0 0 0.0\n0\nLOCAL\n' > /etc/adjtime
hwclock --localtime --hctosys 2>/dev/null || true
touch "$STAMP"
EOF
chmod +x /usr/local/sbin/shahin-firstboot.sh

cat > /etc/systemd/system/shahin-firstboot.service <<'EOF'
[Unit]
Description=Shahin Linux first-boot defaults (English/Farsi, Iran)
ConditionKernelCommandLine=!boot=live
Before=display-manager.service

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/shahin-firstboot.sh

[Install]
WantedBy=multi-user.target
EOF
systemctl enable shahin-firstboot.service
exit 0
HOOK

for H in config/hooks/normal/*.hook.chroot; do chmod +x "$H"; done

echo ">> Building ISO (this takes a while and downloads about 1.5 GB)..."
lb build 2>&1 | tee build.log

ISO="$(ls -1 *.iso | head -n1)"
mv "$ISO" "shahin-linux-${VERSION}-amd64.iso"
sha256sum "shahin-linux-${VERSION}-amd64.iso" > "shahin-linux-${VERSION}-amd64.iso.sha256"
echo ">> Done: $WORK/shahin-linux-${VERSION}-amd64.iso"
echo ">> Test it: qemu-system-x86_64 -m 4G -enable-kvm -cdrom shahin-linux-${VERSION}-amd64.iso"
