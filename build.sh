#!/bin/sh
set -eu

# Abhängigkeiten prüfen
for cmd in zola rsync; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Fehler: '$cmd' ist nicht installiert." >&2
        exit 1
    fi
done

# Prüfen, ob wir im Zola-Projektverzeichnis sind
if [ ! -f "zola.toml" ] && [ ! -f "config.toml" ]; then
    echo "Fehler: zola.toml (oder config.toml) nicht gefunden. Bitte im Projektverzeichnis ausführen." >&2
    exit 1
fi

# Env-Datei laden & Variablen prüfen
ENV_FILE="$HOME/.geheim/geheim.env"
if [ ! -f "$ENV_FILE" ]; then
    echo "Fehler: $ENV_FILE nicht gefunden." >&2
    exit 1
fi
. "$ENV_FILE"

: "${DEPLOY_USER:?Fehler: DEPLOY_USER fehlt in $ENV_FILE}"
: "${DOMAINE:?Fehler: DOMAINE fehlt in $ENV_FILE}"

# Sauberer Neu-Build
rm -rf public
zola build

# Sicherheitsnetz: Abbrechen, falls public/ leer ist
if [ -z "$(ls -A public 2>/dev/null)" ]; then
    echo "Fehler: public/ ist leer. Deploy abgebrochen." >&2
    exit 1
fi

TARGET="${DEPLOY_USER}@${DOMAINE}:/var/www/coding-ahrensburg.de/"

# 1. Trockenlauf (-c vergleicht Checksummen statt Zeitstempel)
echo "=== Trockenlauf ==="
rsync -avczn --delete public/ "$TARGET"

# 2. Bestätigung einholen
printf "\nÄnderungen so live schalten? (j/N): "
read -r ANTWORT

case "$ANTWORT" in
    [jJyY]*)
        echo "=== Live-Deploy ==="
        rsync -avcz --delete public/ "$TARGET"
        echo "Fertig!"
        ;;
    *)
        echo "Abgebrochen. Auf dem Server wurde nichts geändert."
        exit 0
        ;;
esac