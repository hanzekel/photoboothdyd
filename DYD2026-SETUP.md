# MOFCY DYD 2026 Photobooth Setup Guide

Custom fork of Photobooth v4 configured for **MOFCY DYD 2026 ("Take Courage, Youth in Christ — 40 Years in Mission")** with:

- **2 Official Bamboo Designs (4R @ 300 DPI):**
  - `2x3-dyd2026` — 3-shot cut-ready 4R double strip (`1200 × 1800 px` → 4 strips per A4 sheet)
  - `1+3-dyd2026` — 4-shot 4R collage (`1800 × 1200 px` → 2 full 4R prints per A4 sheet)
- **Simplified Guest Kiosk UI:** Only Collage (2 designs), Gallery, Print, and Email buttons shown.
- **Automatic A4 2×4R Print Layout:** `private/src/Processor/PrintProcessor.php` stacks two exact 4R prints on a `2480 × 3508 px` (A4 @ 300 DPI) sheet with crop marks and a center cut line.
- **Windows Epson Print Bridge:** `private/start-epson-printer.bat` sends prints directly to any connected Epson printer on Windows.

---

## Quick Setup on Windows (DDEV + Docker Desktop)

### 1. Prerequisites
1. Install **Docker Desktop** and make sure **Engine running** is green.
2. Install **DDEV** + **mkcert** (and trust local HTTPS certs for browser camera access):
   ```powershell
   mkcert -install
   ```
   *(If Docker pulls fail with TLS `EOF` on PH ISPs with IPv6 MTU 1472, disable IPv6 on your Wi-Fi adapter in `ncpa.cpl`.)*

### 2. Clone & Copy Local Config
```powershell
git clone --recurse-submodules -b dyd2026 https://github.com/hanzekel/photoboothdyd.git photobooth
cd photobooth
copy config\my.config.example.php config\my.config.inc.php
```
> `config/my.config.inc.php` is gitignored so your real Gmail App Password is never committed to GitHub.

### 3. Start Photobooth
```powershell
ddev start
```
- **Main Booth (HTTPS for camera):** `https://photobooth.ddev.site:9443`
- **Admin Panel:** `https://photobooth.ddev.site:9443/admin`
- **Gallery:** `https://photobooth.ddev.site:9443/gallery`

### 4. Camera (iPhone / DSLR / Laptop)
- Connect an **iPhone via USB** (Camo Studio / Iriun / DroidCam) or **DSLR via HDMI capture card**, then select it in your browser's camera picker on `https://photobooth.ddev.site:9443`.

### 5. Enable Epson A4 Printing
1. In **Windows Printer Preferences** for your Epson printer, set default Paper Type to **Glossy / Premium Glossy Photo Paper** and Quality to **High**.
2. Double-click **`private\start-epson-printer.bat`** and keep the console window open during the event.
3. Click **Print** in Photobooth (Result screen or Gallery) — automatically prints 2× 4R per A4 sheet!

### 6. Enable Gmail Email Sending
1. Create a 16-character **Google App Password** (Google Account → Security → 2-Step Verification → App passwords).
2. Open `https://photobooth.ddev.site:9443/admin` → **E-Mail** → enter your Gmail as **Username** & **From Address**, paste the App Password in **Password**, and click **Save**.
