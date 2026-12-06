+++
title = "Schnellanleitung: Server mit NGINX und Let's Encrypt einrichten"
description = "Kurzanleitung: Certbot, NGINX, SSL-Konfiguration, SSH-Schlüssel und Backup-Ordner auf einem Ubuntu-Server."
path = "anleitung"
+++
## Schnellanleitung

```  

sudo apt-get update
sudo apt-get upgrade
sudo snap install --classic certbot
sudo ln -s /snap/bin/certbot /usr/local/bin/certbot
sudo certbot certonly --standalone --cert-name wissen-ahrensburg.de -d coding-ahrensburg.de -d www.coding-ahrensburg.de -d coding-thorsten.de -d www.coding-thorsten.de -d wissen-ahrensburg.de -d www.wissen-ahrensburg.de
sudo apt install nginx-full
sudo rm /etc/nginx/sites-enabled/default
echo -e '#!/bin/sh\nsystemctl stop nginx' | sudo tee /etc/letsencrypt/renewal-hooks/pre/nginx.sh
echo -e '#!/bin/sh\nsystemctl start nginx' | sudo tee /etc/letsencrypt/renewal-hooks/post/nginx.sh
sudo chmod +x /etc/letsencrypt/renewal-hooks/pre/nginx.sh /etc/letsencrypt/renewal-hooks/post/nginx.sh
sudo certbot renew --dry-run
```  
Wir erstellen eine Datei ssl.conf im Ordner /etc/nginx/conf.d.
```  
sudo nano /etc/nginx/conf.d/ssl.conf
```
In die Datei geben wir folgenden Text ein:
``` 
# Zertifikat für coding-ahrensburg.de, coding-thorsten.de und wissen-ahrensburg.de (jeweils mit www)
ssl_certificate     /etc/letsencrypt/live/wissen-ahrensburg.de/fullchain.pem;
ssl_certificate_key /etc/letsencrypt/live/wissen-ahrensburg.de/privkey.pem;
``` 
Wir erstellen eine Datei sicherheit.conf im Ordner /etc/nginx/conf.d.
```
sudo nano /etc/nginx/conf.d/sicherheit.conf
``` 
In die Datei geben wir folgenden Text ein:
```

add_header Strict-Transport-Security "max-age=31536000" always;
add_header X-Content-Type-Options "nosniff" always;
add_header X-Frame-Options "SAMEORIGIN" always;
add_header Referrer-Policy "strict-origin-when-cross-origin" always;

```  
Wir erstellen eine Datei start.conf im Ordner /etc/nginx/conf.d.
``` 
sudo nano /etc/nginx/conf.d/start.conf
```
In die Datei geben wir folgenden Text ein:
```

# HTTP: die Hauptdomain auf HTTPS weiterleiten
server {
    listen 80;
    listen [::]:80;
    server_name wissen-ahrensburg.de;

    access_log off;
    error_log /dev/null crit;

    return 301 https://wissen-ahrensburg.de$request_uri;
}

# HTTP: www und alle Subdomains direkt auf die Hauptdomain weiterleiten
server {
    listen 80;
    listen [::]:80;
    server_name www.wissen-ahrensburg.de *.wissen-ahrensburg.de;

    access_log off;
    error_log /dev/null crit;

    return 301 https://wissen-ahrensburg.de$request_uri;
}

# HTTPS: die Website
server {
    listen 443 ssl;
    listen [::]:443 ssl;
    http2 on;
    server_name wissen-ahrensburg.de;

    include conf.d/ssl.conf;
    include conf.d/sicherheit.conf;

    # Keine Zugriffsprotokolle mit IP-Adressen speichern
    access_log off;
    # Kein Fehlerprotokoll speichern
    error_log /dev/null crit;

    root /var/www/wissen-ahrensburg.de/html;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }

    # Versteckte Dateien wie .git oder .env nie ausliefern
    location ~ /\. {
        deny all;
    }
}
```
### SSH-Schlüssel erstellen auf lokalem Rechner
``` 
ssh-keygen -t ed25519
``` 
### Öffentlichen Schlüssel auf den Server kopieren
``` 
ssh-copy-id root@beispiel.de
``` 

Erstelle eine Datei mit geheim.env 
```  
mkdir -p ~/.geheim
sudo nano ~/.geheim/geheim.env
```  
Geben Sie folgenden Text ein:

```  
DEPLOY_USER="admin"
DOMAINE="ahrendburg.de"

``` 

```
chmod 600 ~/.geheim/geheim.env
``` 

Erstelle einen Ordner:
``` 
mkdir -p /var/www/coding-ahrensburg.de
```
## Website bauen, Beispiel: Build erstellen
```  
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
``` 
Passwort-Datei auf dem Server erstellen
```  

sudo apt update && sudo apt install -y apache2-utils
sudo htpasswd -c /etc/nginx/.htpasswd dein_benutzername
sudo chown root:www-data /etc/nginx/.htpasswd
sudo chmod 640 /etc/nginx/.htpasswd
``` 
Buch passwortschützen
```  
location ^~ /Buch/ {
        auth_basic "Geschützter Bereich";
        auth_basic_user_file /etc/nginx/.htpasswd;
        alias /var/www/geheim/buch;
        try_files $uri $uri/ =404;
    }

``` 
Alte Adresse dauerhaft weiterleiten (301), Beispiel: /anleidung auf /anleitung. Im HTTPS-Block vor `location /` einfügen:
```
location ~ ^/anleidung(/|$) {
        return 301 /anleitung/;
    }
```
Konfiguration prüfen, neu laden und testen:
```
sudo nginx -t
sudo systemctl reload nginx
curl -I https://coding-ahrensburg.de/anleidung
```
mdbook übertragen