+++
title = "Schnellanleitung: Server mit NGINX und Let's Encrypt einrichten"
description = "Kurzanleitung: Certbot, NGINX, SSL-Konfiguration, SSH-Schlüssel und Backup-Ordner auf einem Ubuntu-Server."
path = "anleidung"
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
Erstelle einen Ordner:
``` 
mkdir -p /var/www/coding-ahrensburg.de
```
## Website bauen, Beispiel: Build erstellen
```  
#!/bin/sh
set -e
zola build
rsync -avz --delete public/ root@sssswissen-ahrensburg.de:/var/www/coding-ahrensburg.de/
``` 
