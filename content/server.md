+++
title = "Ubuntu-Server einrichten: Java, .NET und NGINX"
description = "Ubuntu-Server aktualisieren, Java- und .NET-Laufzeit installieren und NGINX mit Let's-Encrypt-Wildcard-Zertifikat einrichten."
path = "server"
+++
## Produktserver einrichten
Ich benutze gern Ubuntu Server, weil ich ihn besser kenne. Wir müssen erst den Ubuntu Server aktualisieren. Wir starten auf dem Rechner das Terminalfenster und geben Folgendes ein: Das ist nur Code.

```bash
ssh root@beispiel.de
```

Jetzt öffnet sich dann ein externer Rechner. Geben Sie Folgendes ein:

```bash
apt-get update
apt-get upgrade
```

## Jetzt benutze ich nur zwei Laufumgebungen
Die laufen auch noch in 20 Jahren ohne Probleme. Außerdem sind sie abwärtskompatibel. Hier sind meine Favoriten, die das versprechen:

* Java
* C#

Andere brauchen keine Laufumgebung, die ihre Versprechen einhalten muss. Diese brauche ich nicht auf dem Server zu installieren, weil sie binär laufen.

* C
* Go
* Rust: Leider sind Bibliotheken und Webframeworks noch nicht ausgereift genug.
* C++

### Java

```bash
# Aktualisiert die Paketquellen
sudo apt update

# Installiert eine aktuelle, schlanke Java-Laufzeitumgebung ohne grafische Komponenten
sudo apt install openjdk-26-jre-headless

# Überprüft die installierte Java-Version
java -version
```

### Dotnet

```bash
sudo apt-get update && sudo apt-get install -y aspnetcore-runtime-10.0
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
Erstellen Sie eine Datei ssl.conf im Ordner /etc/nginx/conf.d.
```  
sudo nano /etc/nginx/conf.d/ssl.conf
```
In die Datei geben Sie folgenden Text ein:
``` 
# Wildcard-Zertifikat für wissen-ahrensburg.de und *.wissen-ahrensburg.de
ssl_certificate     /etc/letsencrypt/live/wissen-ahrensburg.de/fullchain.pem;
ssl_certificate_key /etc/letsencrypt/live/wissen-ahrensburg.de/privkey.pem;
``` 
Erstellen Sie eine Datei sicherheit.conf im Ordner /etc/nginx/conf.d.
```
sudo nano /etc/nginx/conf.d/sicherheit.conf
``` 
In die Datei geben Sie folgenden Text ein:
```

add_header Strict-Transport-Security "max-age=31536000" always;
add_header X-Content-Type-Options "nosniff" always;
add_header X-Frame-Options "SAMEORIGIN" always;
add_header Referrer-Policy "strict-origin-when-cross-origin" always;

```  
Erstellen Sie eine Datei start.conf im Ordner /etc/nginx/conf.d.
``` 
sudo nano /etc/nginx/conf.d/start.conf
```
In die Datei geben Sie folgenden Text ein:
```

# HTTPS: die Website
server {
    listen 443 ssl;
    listen [::]:443 ssl;
    http2 on;
    server_name wissen-ahrensburg.de;

    include conf.d/ssl.conf;
    include conf.d/sicherheit.conf;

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



## Datenbank
* PostgreSQL


## Weiterführende Links

- [Ubuntu Server: Pakete installieren und verwalten](https://ubuntu.com/server/docs/how-to/software/package-management/): Erklärt `apt update` und `apt upgrade`.
- [.NET auf Ubuntu installieren (Microsoft Learn)](https://learn.microsoft.com/de-de/dotnet/core/install/linux-ubuntu-install): Zeigt die Installation der .NET-Laufzeit.
- [OpenJDK: Download und Installation](https://openjdk.org/install/): Offizielle Seite zu OpenJDK.
