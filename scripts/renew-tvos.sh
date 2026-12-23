#!/usr/bin/env zsh
# renew-tvos.sh
# Hält die Signatur von FritzTV auf dem Apple TV gültig.
# Mit kostenloser Apple-ID gilt ein Profil nur 7 Tage. Das Skript prüft die Restlaufzeit der
# zuletzt installierten App und baut und installiert sie rechtzeitig neu (über deploy-tvos.sh).
#
#   ./scripts/renew-tvos.sh                    prüfen, bei weniger als 3 Tagen Restlaufzeit erneuern
#   ./scripts/renew-tvos.sh --force            sofort erneuern
#   ./scripts/renew-tvos.sh --status           nur die Restlaufzeit ausgeben
#   ./scripts/renew-tvos.sh --install-agent    Hintergrunddienst einrichten (alle 6 Stunden und nach dem Anmelden)
#   ./scripts/renew-tvos.sh --uninstall-agent  Hintergrunddienst entfernen
#
# Gebaut wird der Stand des Arbeitsverzeichnisses, wie bei deploy-tvos.sh.
# Protokolle: ~/Library/Logs/FritzTV/ (renew.log, last-deploy.log).

set -u
export PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$PROJECT_DIR/scripts/renew-tvos.sh"
APP="$PROJECT_DIR/build/tvos/DerivedData/Build/Products/Release-appletvos/FritzTV.app"
# Von deploy-tvos.sh nach jeder erfolgreichen Installation abgelegt.
INSTALLED="$PROJECT_DIR/build/tvos/installed"
MIN_DAYS=3
INTERVAL=21600
LABEL="de.home.fritztv.renew"
AGENT="$HOME/Library/LaunchAgents/$LABEL.plist"
LOGDIR="$HOME/Library/Logs/FritzTV"
PROFILE_DIRS=(
    "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
    "$HOME/Library/MobileDevice/Provisioning Profiles"
)

log() { echo "$(date '+%F %T') $*" >> "$LOGDIR/renew.log"; }
notify() { osascript -e "display notification \"$1\" with title \"FritzTV Apple TV\"" >/dev/null 2>&1; }

# Ablauf eines Profils als Unix-Zeit; 0, wenn es fehlt oder nicht lesbar ist.
profile_expiry() {
    [[ -f "$1" ]] || { echo 0; return; }
    local d
    d=$(security cms -D -i "$1" 2>/dev/null | plutil -extract ExpirationDate raw - 2>/dev/null)
    [[ -n "$d" ]] && date -j -u -f '%Y-%m-%dT%H:%M:%SZ' "$d" +%s 2>/dev/null || echo 0
}

# Frühester Ablauf über App und Erweiterungen (Top Shelf hat ein eigenes Profil), gelesen aus den
# Profilen der installierten App; 0, wenn keine Installation bekannt ist.
app_expiry() {
    local earliest=0 e p
    for p in "$INSTALLED"/*.mobileprovision(N); do
        e=$(profile_expiry "$p")
        [[ $e -eq 0 ]] && { echo 0; return; }
        [[ $earliest -eq 0 || $e -lt $earliest ]] && earliest=$e
    done
    echo $earliest
}

# Kennungen der App und ihrer Erweiterungen aus dem zuletzt gebauten Bundle.
bundle_ids() {
    local plist
    for plist in "$APP/Info.plist" "$APP"/PlugIns/*.appex/Info.plist(N); do
        /usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$plist" 2>/dev/null
    done
}

# Alte Profile der App entfernen: Sonst verwendet xcodebuild das vorhandene weiter,
# statt ein frisches mit voller Laufzeit zu holen.
remove_old_profiles() {
    local ids dir p content id
    ids=("${(@f)$(bundle_ids)}")
    [[ ${#ids[@]} -gt 0 && -n "${ids[1]}" ]] || return
    for dir in "${PROFILE_DIRS[@]}"; do
        for p in "$dir"/*.mobileprovision(N); do
            content=$(security cms -D -i "$p" 2>/dev/null) || continue
            for id in "${ids[@]}"; do
                if [[ "$content" == *".$id</string>"* ]]; then
                    log "entferne altes Profil $(basename "$p")"
                    rm -f "$p"
                    break
                fi
            done
        done
    done
}

install_agent() {
    mkdir -p "$(dirname "$AGENT")" "$LOGDIR"
    cat > "$AGENT" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>$SCRIPT</string></array>
  <key>StartInterval</key><integer>$INTERVAL</integer>
  <key>RunAtLoad</key><true/>
  <key>StandardOutPath</key><string>$LOGDIR/launchd.log</string>
  <key>StandardErrorPath</key><string>$LOGDIR/launchd.log</string>
</dict>
</plist>
PLIST
    launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null
    if launchctl bootstrap "gui/$(id -u)" "$AGENT"; then
        echo "✔ Hintergrunddienst eingerichtet: $AGENT"
    else
        echo "❌ Hintergrunddienst ließ sich nicht starten." >&2
        exit 1
    fi
}

uninstall_agent() {
    launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null
    rm -f "$AGENT"
    echo "✔ Hintergrunddienst entfernt."
}

mkdir -p "$LOGDIR"
now=$(date +%s)
exp=$(app_expiry)
left=$(( exp > 0 ? (exp - now) / 3600 : 0 ))

FORCE=0
case "${1:-}" in
    --install-agent) install_agent; exit 0 ;;
    --uninstall-agent) uninstall_agent; exit 0 ;;
    --status)
        if [[ $exp -eq 0 ]]; then
            echo "Keine Installation bekannt: $INSTALLED"
        else
            echo "Signatur gültig bis $(date -r $exp '+%F %H:%M') (noch $left h)"
        fi
        exit 0 ;;
    --force) FORCE=1 ;;
    "") ;;
    *) echo "Unbekannte Option: $1" >&2; exit 2 ;;
esac

if [[ $FORCE -eq 0 && $left -gt $(( MIN_DAYS * 24 )) ]]; then
    log "ok: noch $left h gültig"
    exit 0
fi

# Nicht neben einem anderen Build (auch einem von Hand gestarteten) laufen.
source "$PROJECT_DIR/scripts/build-lock.zsh"
if ! acquire_build_lock; then
    log "übersprungen: anderer Build aktiv"
    exit 0
fi

log "Erneuern nötig (Restlaufzeit $left h, erzwungen: $FORCE)"
remove_old_profiles

"$PROJECT_DIR/scripts/deploy-tvos.sh" > "$LOGDIR/last-deploy.log" 2>&1
rc=$?

if [[ $rc -eq 0 ]] && grep -q "Erfolgreich auf Apple TV installiert" "$LOGDIR/last-deploy.log"; then
    log "installiert, gültig bis $(date -r $(app_expiry) '+%F %H:%M')"
    exit 0
fi

if grep -q "Kein Apple TV automatisch erkannt" "$LOGDIR/last-deploy.log"; then
    reason="Apple TV nicht erreichbar"
elif grep -q "BUILD SUCCEEDED" "$LOGDIR/last-deploy.log"; then
    reason="Installation fehlgeschlagen"
else
    reason="Build fehlgeschlagen, Xcode-Anmeldung prüfen"
fi
log "FEHLER: $reason, siehe last-deploy.log; nächster Versuch beim nächsten Lauf"
if [[ $left -lt 24 ]]; then
    notify "Signatur nicht erneuert ($reason). Restlaufzeit: $left h."
fi
exit 1
