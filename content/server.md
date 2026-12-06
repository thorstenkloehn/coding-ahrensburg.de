+++
title = "Ubuntu-Server einrichten: NGINX mit Wildcard-Zertifikat"
description = "Ubuntu-Server aktualisieren und NGINX mit Let's-Encrypt-Wildcard-Zertifikat und Sicherheits-Headern einrichten."
path = "server"
+++
## Produktionsserver einrichten
Ich benutze gern Ubuntu Server, weil ich ihn besser kenne. Wir müssen erst den Ubuntu Server aktualisieren. Wir starten auf dem Rechner das Terminalfenster und geben Folgendes ein: Das ist nur Code.

```bash
ssh root@beispiel.de
```

Jetzt öffnet sich dann ein externer Rechner. Wir geben Folgendes ein:

```bash
apt-get update
apt-get upgrade
```

## Webserver
### NGINX
```  
sudo apt-get update
sudo apt install nginx-full
sudo rm /etc/nginx/sites-enabled/default
sudo snap install --classic certbot
sudo ln -s /snap/bin/certbot /usr/local/bin/certbot
sudo certbot certonly --manual --preferred-challenges dns --cert-name wissen-ahrensburg.de -d wissen-ahrensburg.de -d '*.wissen-ahrensburg.de'
```
Wir erstellen eine Datei ssl.conf im Ordner /etc/nginx/conf.d.
```  
sudo nano /etc/nginx/conf.d/ssl.conf
```
In die Datei geben wir folgenden Text ein:
``` 
# Wildcard-Zertifikat für wissen-ahrensburg.de und *.wissen-ahrensburg.de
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
