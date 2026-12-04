#!/bin/bash
# AquaNox - RG353V launcher v12 (Box86+Box64+Wine 10.12, Xorg VT2)
# AquaNox - RG353V baslatici v12 (Box86+Box64+Wine 10.12, Xorg VT2)
# CD key: the game only checks that a key was given (it never validates it
# CD key: oyun yalniz key verilmis mi diye bakar (dogrulama yapmaz),
# in single-player. So a dummy key is passed - NO real key is shared.
# tek oyuncuda. Bu yuzden sahte key verilir - GERCEK key paylasilmaz.
# The dummy key skips the key menu and the game starts directly.
# Sahte key key menusunu atlatir, oyun direkt baslar.
# IMPORTANT: Runs as a child of ES. setsid and --scope are NOT enough: systemd
# ONEMLI: ES'nin cocugu olarak calisir. setsid ve --scope YETMEZ: systemd
# kills them when it stops ES. A transient SERVICE (no --scope) is required:
# ES'yi durdurunca onlari da oldurur. Transient SERVICE (--scope yok) sart:
# sudo systemd-run --unit=... --uid=<user> (tested, survives ES stop).
# sudo systemd-run --unit=... --uid=<kullanici> (test edildi, ES durunca yasiyor).
# v7: the unit name MUST be unique. A second run with the same 'aquanox-run'
# v7: birim adi TEKIL olmali. Ayni 'aquanox-run' adiyla ikinci calistirma
# name is rejected with "Unit was already loaded" (old unit stays loaded).
# "Unit was already loaded" hatasiyla reddedilir (eski birim yuklu kalir).
# Fix: unique name from the clock (aquanox-run-<unix time>).
# Cozum: saate gore tekil ad (aquanox-run-<unix zaman>).
# v6: gptokeyb -sudokill REMOVED. Select+Start no longer KILLS the game,
# v6: gptokeyb -sudokill KALDIRILDI. Select+Start artik oyunu OLDURMUYOR,
# it only sends Esc (back to the menu). Exit from the game's own Exit menu.
# yalniz Esc gonderiyor (ana menuye doner). Cikis oyunun kendi Exit menusunden.
# v8: - GAMEDIR is no longer hardcoded /roms2: control.txt $directory (roms/roms2).
# v8: - GAMEDIR artik /roms2 SABIT DEGIL: control.txt $directory (roms/roms2) kullanir.
#     - WINEPREFIX is no longer hardcoded /home/ark: $HOME is used (works on other OSes).
#     - WINEPREFIX artik /home/ark SABIT DEGIL: $HOME kullanir (diger OS'lerde de calisir).
#     - systemd-run --uid is now $USER (ark is not hardcoded).
#     - systemd-run --uid artik $USER (ark sabit degil).
#     - On first launch, if Wine is missing it is downloaded (66 MB, Kron4ek 10.12),
#     - Ilk acilista Wine yoksa internetten indirir (66 MB, Kron4ek 10.12),
#       written to the console so the user understands what is happening.
#       ekranda konsola yazar (kullanici ne oldugunu anlasin diye).
#     - Box64/Box86 are INCLUDED in the package (prebuilt, no download).
#     - Box64/Box86 PAKETE DAHIL (onceden derlenmis indirme yok).
#     - The prefix is not in the package, Wine creates it on first launch (wineboot).
#     - Prefix pakete konmaz, ilk acilista Wine olusturur (wineboot).
# v9: - tar fix: exFAT cannot create symlinks (bin/winecfg, regedit etc. link to wine),
# v9: - tar duzeltmesi: exFAT symlink kuramaz (bin/winecfg, regedit vb. wine'a
#       bagli), tar cikis 2 olur ama dosyalar cikar. Basari olcutu bin/wine'in
#       varligi, tar cikisi degil. v8'de `tar && mv` zinciri tar 2 verince mv'yi
#       atliyordu, ilk kurulum bozuluyordu. Simdi tar cikisi onemsiz, bin/wine
#       kontrol ediliyor, sonra mv yapiliyor.
# v10: - On-screen messages are BILINGUAL (English + Turkish). Each message is
# v10: - Ekrandaki mesajlar IKI DILLI (Ingilizce + Turkce). Her mesaj once
#       written first in English, then in Turkish (Volkan's decision).
#       Ingilizce, sonra Turkce yazilir (Volkan karari).
# v11: - All comments are BILINGUAL (English + Turkish).
# v11: - Tum yorum satirlari IKI DILLI (Ingilizce + Turkce).
# v12: - NO real CD key in the launcher. A dummy key (0000-0000-0000-0000)
# v12: - Baslaticida GERCEK CD key YOK. Sahte key (0000-0000-0000-0000)
#       is passed instead: the game only checks a key was given, it never
#       verilir: oyun yalniz key verilmis mi diye bakar, dogrulama yapmaz.
#       validates it in single-player (device-tested: main menu opens).
#       Tek oyuncuda dogrulama yok (cihazda test edildi: ana menu aciliyor).

# Read control.txt first: $directory (roms/roms2) + controls + $ESUDO
# control.txt'i once oku: $directory (roms/roms2) + kontroller + $ESUDO
source /opt/system/Tools/PortMaster/control.txt

GAMEDIR="/$directory/ports/aquanox"
LOG="$GAMEDIR/log.txt"
WINEPREFIX="$HOME/aquanox-prefix"
WINE_URL="https://github.com/Kron4ek/Wine-Builds/releases/download/10.12/wine-10.12-amd64-wow64.tar.xz"
MYUSER="$(id -un)"

log() { echo "$(date '+%H:%M:%S') $*" >> "$LOG"; }

# Write to the screen (console is visible once ES stops; sudo to tty1)
# Ekrana yaz (ES durunca konsol gorunur; sudo ile tty1'e yaz)
ekran() { echo "$*" | sudo -n tee /dev/tty1 >/dev/null 2>&1; echo "$*"; }

if [ "$1" != "--detached" ]; then
  [ -f "$LOG" ] && mv "$LOG" "$GAMEDIR/log.prev.txt"
  log "=== aquanox.sh basladi (v12, loglu) ==="
  log "GAMEDIR=$GAMEDIR WINEPREFIX=$WINEPREFIX kullanici=$MYUSER"
  UNIT="aquanox-run-$(date +%s)"
  log "transient service ile ayriliyor ($UNIT)"
  sudo -n systemd-run --unit="$UNIT" --uid="$MYUSER" -- bash "$0" --detached >> "$LOG" 2>&1
  log "systemd-run cikis: $?"
  exit 0
fi

sleep 1
log "service kopya basladi, pid $$"
export WINEPREFIX="$WINEPREFIX"
export DISPLAY=:0
export BOX64_LD_LIBRARY_PATH="$GAMEDIR/wine10/lib/wine/x86_64-unix"
export BOX86_LD_LIBRARY_PATH="$GAMEDIR/wine10/lib/wine/i386-unix"
export PATH="$GAMEDIR:$PATH"
CDKEY="0000-0000-0000-0000"

log "control.txt okundu (directory=$directory)"

# --- First setup: download Wine if missing (only once) ---
# --- Ilk kurulum: Wine yoksa indir (yalniz bir kez) ---
if [ ! -x "$GAMEDIR/wine10/bin/wine" ]; then
  log "Wine yok, ilk kurulum basliyor"
  ekran "=============================================="
  ekran "AquaNox first setup"
  ekran "AquaNox ilk kurulum"
  ekran "Downloading Wine (66 MB), internet required."
  ekran "Wine indiriliyor (66 MB), internet gerekli."
  ekran "One-time only, takes a while. Please wait."
  ekran "Bir kez yapilir, biraz surer. Lutfen bekleyin."
  ekran "=============================================="
  cd "$GAMEDIR" || exit 1
  if ! curl -L --progress-bar -o wine10.tar.xz "$WINE_URL" > /dev/tty1 2>&1; then
    log "Wine indirme HATASI"
    ekran "Wine download failed! Check your internet and try again."
    ekran "Wine indirilemedi! Interneti kontrol edip tekrar deneyin."
    sudo -n systemctl start emulationstation.service
    sudo -n chvt 1
    exit 1
  fi
  log "Wine indi, cikartiliyor"
  ekran "Extracting Wine, please wait..."
  ekran "Wine cikartiliyor, lutfen bekleyin..."
  # NOTE: tar cannot create symlinks on exFAT (bin/winecfg, regedit etc. link to wine),
  # exit code is 2 but the files extract. Success = bin/wine exists.
  # NOT: tar exFAT'ta symlink kuramaz (bin/winecfg, regedit vb. wine'a bagli),
  # cikis 2 olur ama dosyalar cikar. Basari olcutu bin/wine'in varligi.
  tar -xf wine10.tar.xz
  log "tar cikis: $? (symlink hatalari normal, exFAT)"
  if [ ! -x "wine-10.12-amd64-wow64/bin/wine" ]; then
    log "Wine cikarma HATASI (bin/wine yok)"
    ekran "Wine extraction failed! Try again."
    ekran "Wine cikartilamadi! Tekrar deneyin."
    sudo -n systemctl start emulationstation.service
    sudo -n chvt 1
    exit 1
  fi
  mv wine-10.12-amd64-wow64 wine10 && rm -f wine10.tar.xz
  if [ ! -x "$GAMEDIR/wine10/bin/wine" ]; then
    log "Wine tasiyma HATASI"
    ekran "Wine install failed! Try again."
    ekran "Wine kurulamadi! Tekrar deneyin."
    sudo -n systemctl start emulationstation.service
    sudo -n chvt 1
    exit 1
  fi
  log "Wine kuruldu: $GAMEDIR/wine10"
  ekran "Wine installed. Preparing game settings..."
  ekran "Wine kuruldu. Oyun ayarlari hazirlaniyor..."
  # Create the prefix (Wine does it, not the game). If it fails, the game creates it.
  # Prefixi olustur (Wine yapar, oyun degil). Basarisiz olursa oyun kendi olusturur.
  ./box64-0.3.8 wine10/bin/wine wineboot --init >> "$LOG" 2>&1
  log "wineboot cikis: $? (prefix: $WINEPREFIX)"
  ekran "Setup done, starting the game..."
  ekran "Kurulum bitti, oyun aciliyor..."
fi

log "ES durduruluyor"
sudo -n systemctl stop emulationstation.service
log "ES stop cikis: $? (ES: $(systemctl is-active emulationstation.service))"
sleep 1

log "Xorg baslatiliyor"
sudo -n openvt -c 2 -f -s -- Xorg :0 vt2 -ac >> "$LOG" 2>&1
log "openvt cikis: $?"
sleep 2
for i in $(seq 1 20); do DISPLAY=:0 xdpyinfo >/dev/null 2>&1 && break; sleep 0.5; done
if DISPLAY=:0 xdpyinfo >/dev/null 2>&1; then log "X hazir"; else log "X HAZIR DEGIL!"; fi

export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"
# No kill: only -c, no process name and no -sudokill (Select+Start = Esc, menu)
# kill YOK: yalniz -c, surec adi ve -sudokill verilmez (Select+Start = Esc, menu)
sudo -n /opt/system/Tools/PortMaster/gptokeyb -c "$GAMEDIR/aquanox.gptk" >> "$LOG" 2>&1 &
log "gptokeyb baslatildi (kill kapali), pid $!"

log "Oyun baslatiliyor (-cdkey $CDKEY)"
cd "$GAMEDIR"
./box64-0.3.8 wine10/bin/wine Aqua.exe -cdkey "$CDKEY" >> "$LOG" 2>&1
log "Oyun bitti, cikis: $?"

log "Temizlik"
pkill -x gptokeyb 2>/dev/null
pkill -x gptokeyb2 2>/dev/null
sudo -n pkill -x Xorg 2>/dev/null
sudo -n systemctl start emulationstation.service
sudo -n chvt 1
log "=== bitti, ES geri acildi ==="
