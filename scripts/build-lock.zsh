# build-lock.zsh
# Gemeinsame Sperre der Build-Skripte: XcodeGen und xcodebuild vertragen keinen zweiten Lauf
# daneben. Einbinden mit `source`, dann `acquire_build_lock` aufrufen (Rückgabe 1: belegt).
# Der Kern hält die Sperre für den Prozess und gibt sie mit dessen Ende frei, auch nach Abbruch
# oder Absturz; es bleibt nichts liegen. Aufgerufene Skripte erben sie über FRITZTV_BUILD_LOCK.

zmodload zsh/system

acquire_build_lock() {
    [[ -n "${FRITZTV_BUILD_LOCK:-}" ]] && return 0
    local file="$PROJECT_DIR/build/.build.lock"
    mkdir -p "$PROJECT_DIR/build"
    : >> "$file"
    zsystem flock -t 0 -f BUILD_LOCK_FD "$file" 2>/dev/null || return 1
    export FRITZTV_BUILD_LOCK=1
}
