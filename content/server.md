+++
title = "Server"
description = "Produktserver Einrichten "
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
Weil die auch noch in 20 Jahren ohne Probleme laufen. Außerdem sind sie abwärtskompatibel. Hier sind meine Favoriten, die das versprechen:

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
Erstelle eine Datei ssl.conf in einem Ordner /etc/nginx/conf.d
```  
sudo nano /etc/nginx/conf.d/ssl.conf
```
In die Datei geben Sie folgenden Text ein:
``` 
# Wildcard-Zertifikat für wissen-ahrensburg.de und *.wissen-ahrensburg.de
ssl_certificate     /etc/letsencrypt/live/wissen-ahrensburg.de/fullchain.pem;
ssl_certificate_key /etc/letsencrypt/live/wissen-ahrensburg.de/privkey.pem;
``` 
## Datenbank
* PostgreSQL


## Weiterführende Links

- [Ubuntu Server: Pakete installieren und verwalten](https://ubuntu.com/server/docs/how-to/software/package-management/): Erklärt `apt update` und `apt upgrade`.
- [.NET auf Ubuntu installieren (Microsoft Learn)](https://learn.microsoft.com/de-de/dotnet/core/install/linux-ubuntu-install): Zeigt die Installation der .NET-Laufzeit.
- [OpenJDK: Download und Installation](https://openjdk.org/install/): Offizielle Seite zu OpenJDK.
