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

# HTTPS: www und alle Subdomains ohne eigenen Block auf die Hauptdomain weiterleiten
server {
    listen 443 ssl;
    listen [::]:443 ssl;
    http2 on;
    server_name www.wissen-ahrensburg.de *.wissen-ahrensburg.de;

    include conf.d/ssl.conf;
    include conf.d/sicherheit.conf;

    access_log off;
    error_log /dev/null crit;

    return 301 https://wissen-ahrensburg.de$request_uri;
}


``` 

### Weiterleitung von HTTP auf HTTPS
Der erste `server`-Block nimmt Aufrufe über Port 80 (HTTP, unverschlüsselt) an. Mit `return 301 https://wissen-ahrensburg.de$request_uri;` schickt er den Browser dauerhaft zur gleichen Adresse mit `https://`. Der Domainname steht fest in der Zeile, so sieht man beim Lesen sofort, wohin die Weiterleitung führt. `$request_uri` ist der Pfad mit allen Parametern. So landet zum Beispiel `http://wissen-ahrensburg.de/server/` auf `https://wissen-ahrensburg.de/server/`. Der zweite `server`-Block nimmt Aufrufe über Port 80 für `www` und alle anderen Subdomains an. Bei `server_name` steht dafür `*.wissen-ahrensburg.de`. Der Stern steht für jede Subdomain, zum Beispiel `blog`. Dieser Block leitet nicht auf die gleiche Subdomain mit `https://` weiter, sondern in einem Schritt direkt auf `https://wissen-ahrensburg.de`. So wird `http://blog.wissen-ahrensburg.de/server/` sofort zu `https://wissen-ahrensburg.de/server/`. Soll eine Subdomain später eigene Inhalte zeigen, braucht sie einen eigenen HTTPS-Block und zusätzlich einen eigenen Port-80-Block mit ihrem genauen Namen, der auf `https://$host$request_uri` weiterleitet. Ein genauer Name hat bei `server_name` Vorrang vor einem Namen mit Stern.

### Weiterleitung von www und anderen Subdomains auf die Hauptdomain
Der letzte `server`-Block antwortet auf `https://www.wissen-ahrensburg.de` und auf jede andere Subdomain, die keinen eigenen HTTPS-Block hat, zum Beispiel `https://blog.wissen-ahrensburg.de`. Er leitet dauerhaft auf `https://wissen-ahrensburg.de` weiter, der Pfad bleibt erhalten. So ist die Website nur unter einer Adresse erreichbar und erscheint nicht doppelt unter vielen Subdomains. Ohne diesen Block würde NGINX unbekannte Subdomains mit dem ersten HTTPS-Block beantworten und dort die Website zeigen. Auch dieser Block braucht das Zertifikat (`ssl.conf`), denn der Browser baut erst eine verschlüsselte Verbindung auf, bevor er die Weiterleitung erhält. Bekommt eine Subdomain später einen eigenen HTTPS-Block mit ihrem genauen Namen, gilt dieser Block für sie nicht mehr. Aufrufe über HTTP leitet schon der zweite Port-80-Block direkt auf die Hauptdomain weiter, siehe oben. Das Wildcard-Zertifikat deckt alle Subdomains ab. Damit `www` überhaupt auf den Server zeigt, braucht die Domain einen DNS-Eintrag für `www` (oder für `*`).

### Subdomain mit eigenem Inhalt
Soll eine Subdomain später eine eigene Website zeigen, zum Beispiel `blog.wissen-ahrensburg.de`, ergänzen wir in start.conf zwei Blöcke mit ihrem genauen Namen. Der Port-80-Block leitet auf dieselbe Subdomain mit `https://` weiter, nicht auf die Hauptdomain. `$host` ist dabei der aufgerufene Domainname, hier also `blog.wissen-ahrensburg.de`:
```
# HTTP: blog auf HTTPS weiterleiten
server {
    listen 80;
    listen [::]:80;
    server_name blog.wissen-ahrensburg.de;

    access_log off;
    error_log /dev/null crit;

    return 301 https://$host$request_uri;
}

# HTTPS: die Website von blog
server {
    listen 443 ssl;
    listen [::]:443 ssl;
    http2 on;
    server_name blog.wissen-ahrensburg.de;

    include conf.d/ssl.conf;
    include conf.d/sicherheit.conf;

    access_log off;
    error_log /dev/null crit;

    root /var/www/blog.wissen-ahrensburg.de/html;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }

    location ~ /\. {
        deny all;
    }
}
```
Weil `blog.wissen-ahrensburg.de` ein genauer Name ist, nimmt NGINX diese Blöcke statt der Blöcke mit `*.wissen-ahrensburg.de`. Ohne den Port-80-Block würde `http://blog.wissen-ahrensburg.de` weiter auf die Hauptdomain umgeleitet. Das Wildcard-Zertifikat gilt auch für diese Subdomain. Den Ordner für die Inhalte legen wir mit `sudo mkdir -p /var/www/blog.wissen-ahrensburg.de/html` an.

### Keine Zugriffsprotokolle speichern
NGINX schreibt sonst jeden Aufruf mit IP-Adresse in die Datei /var/log/nginx/access.log. Die Zeile `access_log off;` schaltet das ab. Sie steht in allen `server`-Blöcken, denn sie gilt immer nur für den Block, in dem sie steht. Das Fehlerprotokoll kann ebenfalls IP-Adressen enthalten. Die Zeile `error_log /dev/null crit;` schickt Fehlermeldungen nach /dev/null. Das ist ein Ort unter Linux, an dem alles sofort verworfen wird. So wird kein Fehlerprotokoll gespeichert. Auch diese Zeile steht in allen `server`-Blöcken, also auch in den Weiterleitungen. Der Nachteil: Bei Fehlern auf der Website sehen wir selbst keine Meldung mehr. Zur Fehlersuche können wir die Zeile vorübergehend auf `error_log /var/log/nginx/error.log;` ändern und die Datei danach wieder löschen. Wenn keine Logs gespeichert werden, muss das auch so in der [Datenschutzerklärung](@/datenschutz.md) stehen.

Zur Sicherheit schalten wir die Zugriffsprotokolle auch in der Hauptdatei /etc/nginx/nginx.conf ab. Die Einstellung dort gilt für jeden `server`-Block, auch für einen, den wir später anlegen und in dem wir `access_log off;` vergessen.
```
sudo nano /etc/nginx/nginx.conf
```
Im Bereich `http { … }` suchen wir die Zeile:
```
access_log /var/log/nginx/access.log;
```
und ändern sie in:
```
access_log off;
```

Wir prüfen die Konfiguration und laden NGINX neu:
```
sudo nginx -t
sudo systemctl reload nginx
```
Alte Protokolle, die schon gespeichert sind, löschen wir:
```
sudo rm /var/log/nginx/access.log*
```
Auch im Fehlerprotokoll können noch IP-Adressen von früher stehen. Die aktuelle Datei error.log leeren wir nur, statt sie zu löschen. NGINX schreibt allgemeine Meldungen, etwa beim Start, weiter in diese Datei (Einstellung in /etc/nginx/nginx.conf). Würden wir sie löschen, schriebe NGINX bis zum nächsten Neustart in eine unsichtbare Datei weiter. Ältere Kopien (error.log.1, error.log.2.gz usw.) löschen wir:
```
sudo truncate -s 0 /var/log/nginx/error.log
sudo rm /var/log/nginx/error.log.*
```

### Konfiguration prüfen und neu laden
Nach jeder Änderung an start.conf, ssl.conf, sicherheit.conf oder nginx.conf prüfen wir zuerst die Konfiguration:
```
sudo nginx -t
```
Ist alles in Ordnung, meldet NGINX:
```
nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
nginx: configuration file /etc/nginx/nginx.conf test is successful
```
Erst dann laden wir NGINX neu:
```
sudo systemctl reload nginx
```
`reload` übernimmt die neue Konfiguration, ohne laufende Verbindungen abzubrechen. Meldet `nginx -t` einen Fehler, laden wir nicht neu. Die Meldung nennt die Datei und die Zeile, zum Beispiel ein fehlendes Semikolon. Wir beheben den Fehler und prüfen noch einmal.

## Datenbank
### PostgreSQL
Für Anwendungen, die Daten speichern müssen, installieren wir die Datenbank PostgreSQL. Für die statische Zola-Seite selbst brauchen wir sie nicht.
```
sudo apt install postgresql
```
Nach der Installation läuft PostgreSQL sofort. Das prüfen wir mit:
```
sudo systemctl status postgresql
```
Bei der Installation legt Ubuntu den Benutzer `postgres` an. Er ist der Verwalter der Datenbank. Mit ihm öffnen wir die Kommandozeile `psql`:
```
sudo -u postgres psql
```
Für jede Anwendung legen wir einen eigenen Datenbankbenutzer und eine eigene Datenbank an. `beispiel` und `geheimes-passwort` ersetzen wir durch eigene Werte:
```
CREATE ROLE beispiel WITH LOGIN PASSWORD 'geheimes-passwort';
CREATE DATABASE beispiel OWNER beispiel;
```
Jeder SQL-Befehl endet mit einem Semikolon. Mit `\q` (ohne Semikolon) verlassen wir `psql` wieder.

PostgreSQL nimmt standardmäßig nur Verbindungen vom eigenen Server an (`listen_addresses = 'localhost'`). Das lassen wir so, denn die Anwendung läuft auf demselben Server. So ist die Datenbank aus dem Internet nicht erreichbar.


## Firewall mit ufw
Eine Firewall lässt nur die Verbindungen durch, die wir ausdrücklich erlauben. Unter Ubuntu nehmen wir dafür `ufw` (Uncomplicated Firewall). Meist ist es schon installiert, sonst:
```
sudo apt install ufw
```
**Wichtig:** Zuerst erlauben wir SSH (Port 22). Schalten wir die Firewall ohne diese Regel ein, sperren wir uns selbst aus und kommen nicht mehr per `ssh` auf den Server.
```
sudo ufw allow 22/tcp
```
Danach erlauben wir HTTP (Port 80) und HTTPS (Port 443) für NGINX:
```
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
```
Jetzt schalten wir die Firewall ein. Die Rückfrage beantworten wir mit `y`:
```
sudo ufw enable
```
Alle anderen eingehenden Verbindungen werden nun abgewiesen. Welche Regeln gelten, zeigt:
```
sudo ufw status verbose
```
Den Port von PostgreSQL (5432) öffnen wir nicht. Die Datenbank soll nur vom Server selbst erreichbar sein.

## SSH mit Schlüsseln absichern
Statt mit einem Passwort melden wir uns mit einem SSH-Schlüssel an. Ein Schlüssel lässt sich praktisch nicht erraten. Danach schalten wir die Anmeldung mit Passwort ganz ab.

### Schlüssel erzeugen
Den Schlüssel erzeugen wir auf dem **eigenen Rechner**, nicht auf dem Server:
```bash
ssh-keygen -t ed25519
```
Die Fragen nach dem Speicherort bestätigen wir mit Enter. Für den Schlüssel vergeben wir eine Passphrase. Dann entstehen zwei Dateien: ~/.ssh/id_ed25519 ist der private Schlüssel, er bleibt immer auf dem eigenen Rechner und wird nie weitergegeben. ~/.ssh/id_ed25519.pub ist der öffentliche Schlüssel, er kommt auf den Server.

### Öffentlichen Schlüssel auf den Server kopieren
Ebenfalls auf dem eigenen Rechner:
```bash
ssh-copy-id root@beispiel.de
```
Wir geben ein letztes Mal das Passwort des Servers ein. Danach testen wir die Anmeldung:
```bash
ssh root@beispiel.de
```
Fragt der Server jetzt nur noch nach der Passphrase des Schlüssels und nicht mehr nach dem Server-Passwort, hat es geklappt.

### Anmeldung mit Passwort abschalten
**Wichtig:** Diesen Schritt machen wir erst, wenn die Anmeldung mit Schlüssel funktioniert. Das Terminal mit der laufenden SSH-Verbindung lassen wir offen, bis alles getestet ist. Sonst sperren wir uns aus.

Ubuntu liest zuerst die Dateien im Ordner /etc/ssh/sshd_config.d. Bei SSH gilt der erste Wert, der für eine Einstellung gefunden wird. Damit unsere Einstellungen Vorrang haben, beginnt der Dateiname mit `00`:
```
sudo nano /etc/ssh/sshd_config.d/00-haertung.conf
```
In die Datei geben wir folgenden Text ein:
```
# Keine Anmeldung mit Passwort
PasswordAuthentication no
KbdInteractiveAuthentication no
# root darf sich nur mit Schlüssel anmelden
PermitRootLogin prohibit-password
```
Wir prüfen die Konfiguration und starten SSH neu:
```
sudo sshd -t
sudo systemctl restart ssh
```
Meldet `sshd -t` nichts, ist die Konfiguration in Ordnung. Jetzt testen wir in einem **zweiten** Terminal, ob die Anmeldung mit Schlüssel noch klappt. Erst dann schließen wir das erste Terminal.

## SSH mit fail2ban schützen
Im Internet versuchen Programme ständig, sich per SSH mit erratenen Passwörtern anzumelden. `fail2ban` liest die Anmeldeversuche mit. Scheitert eine IP-Adresse zu oft, sperrt `fail2ban` sie für eine bestimmte Zeit in der Firewall.
```
sudo apt install fail2ban
```
Unter Ubuntu ist der Schutz für SSH nach der Installation schon eingeschaltet. Das steht in der Datei /etc/fail2ban/jail.d/defaults-debian.conf. Eigene Einstellungen schreiben wir nicht in die Datei jail.conf, denn sie wird bei Updates überschrieben. Wir legen dafür die Datei jail.local an:
```
sudo nano /etc/fail2ban/jail.local
```
In die Datei geben wir folgenden Text ein:
```
[sshd]
enabled  = true
# Nach 5 Fehlversuchen ...
maxretry = 5
# ... innerhalb von 10 Minuten ...
findtime = 10m
# ... wird die IP-Adresse 1 Stunde gesperrt
bantime  = 1h
```
Wir starten `fail2ban` neu und prüfen, ob der Schutz für SSH läuft:
```
sudo systemctl restart fail2ban
sudo fail2ban-client status sshd
```
Die Ausgabe zeigt, wie viele Fehlversuche es gab und welche IP-Adressen gerade gesperrt sind. Haben wir uns selbst ausgesperrt, können wir die Sperre von einem anderen Anschluss aus aufheben. `203.0.113.5` ersetzen wir durch die gesperrte IP-Adresse:
```
sudo fail2ban-client set sshd unbanip 203.0.113.5
```

## Automatische Sicherheitsupdates mit unattended-upgrades
Sicherheitslücken werden oft schnell ausgenutzt. Deshalb soll der Server Sicherheitsupdates selbst einspielen. Das erledigt unter Ubuntu das Paket `unattended-upgrades`. Es ist normalerweise schon installiert und spielt Sicherheitsupdates einmal am Tag ein. Fehlt es, installieren wir es:
```
sudo apt install unattended-upgrades
```
Ob es eingeschaltet ist, steht in der Datei /etc/apt/apt.conf.d/20auto-upgrades:
```
cat /etc/apt/apt.conf.d/20auto-upgrades
```
Dort sollten diese beiden Zeilen stehen. Die `1` bedeutet: jeden Tag die Paketlisten aktualisieren und Updates einspielen. Eine `0` schaltet das ab.
```
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
```
Mit einem Testlauf sehen wir, welche Updates eingespielt würden, ohne dass etwas verändert wird:
```
sudo unattended-upgrade -v --dry-run
```
Was bei den echten Läufen passiert ist, steht im Ordner /var/log/unattended-upgrades.

### Neustart nach Updates
Manche Updates, etwa für den Linux-Kernel, wirken erst nach einem Neustart. Standardmäßig startet `unattended-upgrades` den Server nicht selbst neu. Ob ein Neustart nötig ist, zeigt diese Datei. Gibt es sie, starten wir den Server bei Gelegenheit mit `sudo reboot` neu:
```
ls /var/run/reboot-required
```
Soll der Server stattdessen selbst nachts neu starten, tragen wir das in die Datei /etc/apt/apt.conf.d/50unattended-upgrades ein:
```
sudo nano /etc/apt/apt.conf.d/50unattended-upgrades
```
Dort suchen wir die beiden Zeilen, entfernen die `//` am Anfang und setzen die Werte so:
```
Unattended-Upgrade::Automatic-Reboot "true";
Unattended-Upgrade::Automatic-Reboot-Time "04:00";
```
Dann startet der Server nur, wenn ein Neustart nötig ist, und zwar um 4 Uhr nachts. Während des Neustarts ist die Website kurz nicht erreichbar.

## Backups mit rsync
Auf einem eigenen Server sind wir selbst für Backups zuständig. Wir holen die wichtigen Dateien regelmäßig mit `rsync` auf den **eigenen Rechner**. So bleibt eine Kopie erhalten, auch wenn der Server ausfällt. `rsync` überträgt beim nächsten Mal nur, was sich geändert hat. Es ist unter Ubuntu meist schon installiert, sonst auf beiden Rechnern:
```
sudo apt install rsync
```

### Was gesichert wird
* /var/www: die Dateien der Websites
* /etc/nginx: die Konfiguration von NGINX
* /etc/letsencrypt: die Zertifikate
* /etc/ssh/sshd_config.d und /etc/fail2ban/jail.local: unsere Einstellungen
* die Datenbanken von PostgreSQL

### Dateien sichern
Die Befehle geben wir auf dem eigenen Rechner ein. Zuerst legen wir einen Ordner für das Backup an:
```bash
mkdir -p ~/backup/server
```
Dann holen wir die Ordner vom Server:
```bash
rsync -avz root@beispiel.de:/var/www ~/backup/server/
rsync -avz root@beispiel.de:/etc/nginx ~/backup/server/
rsync -avz root@beispiel.de:/etc/letsencrypt ~/backup/server/
rsync -avz root@beispiel.de:/etc/ssh/sshd_config.d ~/backup/server/
rsync -avz root@beispiel.de:/etc/fail2ban/jail.local ~/backup/server/
```
Was die Optionen bedeuten:
* `-a` (Archiv) überträgt Unterordner und behält Rechte, Zeiten und Verknüpfungen bei.
* `-v` zeigt, welche Dateien übertragen werden.
* `-z` komprimiert die Daten bei der Übertragung.

Steht hinter dem Quellordner kein Schrägstrich (`/var/www`), legt `rsync` im Ziel einen Ordner `www` an. Mit Schrägstrich (`/var/www/`) würde nur der Inhalt kopiert. Mit der Option `-n` macht `rsync` einen Testlauf und zeigt nur, was es tun würde.

### Datenbank sichern
Eine laufende Datenbank sichern wir nicht durch Kopieren ihrer Dateien, sondern mit `pg_dump`. Der Befehl schreibt den Inhalt der Datenbank als SQL-Text. Auch diesen Befehl geben wir auf dem eigenen Rechner ein. `beispiel` ist der Name der Datenbank:
```bash
ssh root@beispiel.de "sudo -u postgres pg_dump beispiel" > ~/backup/server/beispiel.sql
```

### Backup sicher aufbewahren
Das Backup enthält den privaten Schlüssel der Zertifikate und alle Daten der Datenbank. Wir bewahren es deshalb nur auf einem verschlüsselten Datenträger auf und geben es nicht weiter. Ein Backup ist nur etwas wert, wenn es sich zurückspielen lässt. Wir prüfen deshalb ab und zu, ob die Dateien vollständig sind.

### Dateien wiederherstellen
Zum Zurückspielen tauschen wir bei `rsync` Quelle und Ziel. Alle Befehle geben wir auf dem eigenen Rechner ein. Diesmal steht hinter dem Quellordner ein Schrägstrich, damit nur der Inhalt in den vorhandenen Ordner auf dem Server kopiert wird.

Zuerst machen wir mit `-n` einen Testlauf. `rsync` zeigt dann nur, welche Dateien es überschreiben würde:
```bash
rsync -avzn --chown=root:root ~/backup/server/www/ root@beispiel.de:/var/www/
```
Stimmt die Liste, spielen wir die Dateien ohne `-n` zurück. Wir nehmen nur die Zeilen, die wir wirklich brauchen:
```bash
rsync -avz --chown=root:root ~/backup/server/www/ root@beispiel.de:/var/www/
rsync -avz --chown=root:root ~/backup/server/nginx/ root@beispiel.de:/etc/nginx/
rsync -avz --chown=root:root ~/backup/server/letsencrypt/ root@beispiel.de:/etc/letsencrypt/
rsync -avz --chown=root:root ~/backup/server/sshd_config.d/ root@beispiel.de:/etc/ssh/sshd_config.d/
rsync -avz --chown=root:root ~/backup/server/jail.local root@beispiel.de:/etc/fail2ban/jail.local
```
`--chown=root:root` sorgt dafür, dass die Dateien auf dem Server wieder `root` gehören und nicht dem Benutzer des eigenen Rechners. `-a` behält die Rechte bei. So bleiben die privaten Schlüssel der Zertifikate nur für `root` lesbar.

**Danach die Dienste neu laden.** Neue Konfigurationsdateien wirken erst, wenn der Dienst sie neu einliest. Wir melden uns auf dem Server an und prüfen vorher jeweils die Konfiguration:
```bash
sudo nginx -t
sudo systemctl reload nginx
sudo sshd -t
sudo systemctl restart ssh
sudo systemctl restart fail2ban
```
**Vorsicht bei SSH:** Nach dem Zurückspielen von sshd_config.d lassen wir die laufende Verbindung offen und testen die Anmeldung in einem zweiten Terminal, wie im Abschnitt zu den SSH-Schlüsseln beschrieben.

Auf einem neuen Server installieren wir zuerst NGINX, Certbot und fail2ban wie oben beschrieben und spielen erst dann die Dateien zurück. Die Zertifikate in /etc/letsencrypt lassen sich danach mit Certbot wie gewohnt erneuern, denn die Einstellungen dafür liegen im selben Ordner.

### Datenbank wiederherstellen
Eine Sicherung aus `pg_dump` spielen wir mit `psql` zurück. Alle Befehle geben wir auf dem eigenen Rechner ein. `beispiel` ist wie oben der Name der Datenbank und des Datenbankbenutzers.

**Vorher:** Der Datenbankbenutzer muss auf dem Server schon existieren, denn `pg_dump` sichert keine Benutzer. Auf einem neuen Server legen wir ihn zuerst wie im Abschnitt PostgreSQL mit `CREATE ROLE` an. Anwendungen, die die Datenbank benutzen, halten wir während der Wiederherstellung an.

**Aktuellen Stand sichern:** Bevor wir etwas löschen, sichern wir den jetzigen Stand. So können wir zurück, falls wir die falsche Datei erwischen:
```bash
ssh root@beispiel.de "sudo -u postgres pg_dump beispiel" > ~/backup/server/beispiel-vor-wiederherstellung.sql
```
**Alte Datenbank löschen und leer neu anlegen:** `dropdb` löscht die Datenbank mit allen Daten. `createdb` legt sie leer wieder an, mit dem Benutzer `beispiel` als Besitzer. `-T template0` nimmt eine ganz leere Vorlage, so wie es die PostgreSQL-Dokumentation für das Zurückspielen empfiehlt:
```bash
ssh root@beispiel.de "sudo -u postgres dropdb beispiel"
ssh root@beispiel.de "sudo -u postgres createdb -T template0 -O beispiel beispiel"
```
**Sicherung zurückspielen:** Den Dateinamen ersetzen wir durch die Sicherung, die wir zurückspielen wollen:
```bash
ssh root@beispiel.de "sudo -u postgres psql -X -1 --set ON_ERROR_STOP=on beispiel" < ~/backup/server/beispiel-2026-12-06.sql
```
Was die Optionen bedeuten:
* `-X` startet `psql` ohne persönliche Einstellungen.
* `-1` spielt alles in einem Schritt ein. Tritt ein Fehler auf, wird nichts übernommen, und wir haben keine halb wiederhergestellte Datenbank.
* `--set ON_ERROR_STOP=on` bricht beim ersten Fehler ab.

**Danach:** PostgreSQL braucht nach dem Einspielen neue Statistiken, damit Abfragen schnell laufen:
```bash
ssh root@beispiel.de "sudo -u postgres vacuumdb --analyze-only beispiel"
```
Danach starten wir die Anwendungen wieder.

### Wiederherstellung testen
Ob ein Backup taugt, wissen wir erst, wenn wir es zurückgespielt haben. Das testen wir regelmäßig, zum Beispiel einmal im Monat, ohne die laufende Website oder die echte Datenbank anzufassen. Alle Befehle geben wir auf dem eigenen Rechner ein.

**Dateien vergleichen:** `rsync` kann im Testlauf zeigen, wo sich Backup und Server unterscheiden. `-c` vergleicht dabei den Inhalt jeder Datei und nicht nur Größe und Datum:
```bash
rsync -avznc root@beispiel.de:/var/www/ ~/backup/server/www/
rsync -avznc root@beispiel.de:/etc/nginx/ ~/backup/server/nginx/
rsync -avznc root@beispiel.de:/etc/letsencrypt/ ~/backup/server/letsencrypt/
```
Wegen `-n` wird nichts kopiert. Listet `rsync` keine Dateien auf, ist das Backup auf dem Stand des Servers. Werden Dateien aufgelistet, haben sie sich seit dem letzten Backup geändert oder fehlen im Backup.

**Datenbank in eine Test-Datenbank einspielen:** Wir spielen die Sicherung nicht in die echte Datenbank, sondern in eine neue Datenbank `beispiel_test`:
```bash
ssh root@beispiel.de "sudo -u postgres createdb -T template0 -O beispiel beispiel_test"
ssh root@beispiel.de "sudo -u postgres psql -X -1 --set ON_ERROR_STOP=on beispiel_test" < ~/backup/server/beispiel-2026-12-06.sql
```
Läuft der zweite Befehl ohne Fehlermeldung durch, lässt sich die Sicherung einspielen. Dann sehen wir nach, ob die Tabellen da sind:
```bash
ssh root@beispiel.de "sudo -u postgres psql -d beispiel_test -c '\dt'"
```
`\dt` listet alle Tabellen auf. Sie sollten dieselben sein wie in der echten Datenbank. Zum Schluss löschen wir die Test-Datenbank wieder:
```bash
ssh root@beispiel.de "sudo -u postgres dropdb beispiel_test"
```
Klappt einer der Schritte nicht, ist das Backup unvollständig. Dann suchen wir den Fehler, bevor wir das Backup wirklich brauchen.

### Backups automatisch mit cron
Damit wir das Backup nicht vergessen, lassen wir es jede Nacht automatisch laufen. Das übernimmt `cron` auf dem **eigenen Rechner**. Der Rechner muss dafür zu dieser Zeit eingeschaltet sein, sonst fällt das Backup für diese Nacht aus.

**Eigener Schlüssel für das Backup:** `cron` kann keine Passphrase eingeben. Deshalb erzeugen wir einen zweiten Schlüssel ohne Passphrase, nur für das Backup:
```bash
ssh-keygen -t ed25519 -f ~/.ssh/backup_server -N ""
ssh-copy-id -i ~/.ssh/backup_server.pub root@beispiel.de
```
Wer diese Datei hat, kommt ohne Passphrase auf den Server. Der eigene Rechner muss deshalb gut geschützt sein, am besten mit verschlüsselter Festplatte.

**Backup-Skript:** Alle Befehle schreiben wir in ein Skript:
```bash
nano ~/backup/server-backup.sh
```
In die Datei geben wir folgenden Text ein:
```bash
#!/bin/bash
# Bei einem Fehler sofort abbrechen
set -e

# Damit cron Meldungen auf dem Desktop anzeigen kann
export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus"

# Fehler ins Protokoll schreiben, auf dem Desktop melden und abbrechen
fehler() {
    echo "$(date): FEHLER: $1"
    notify-send -u critical "Backup fehlgeschlagen" "$1"
    exit 1
}

# Bricht ein Befehl ab, zum Beispiel rsync oder ssh, wird fehler aufgerufen
trap 'fehler "Befehl in Zeile $LINENO ist fehlgeschlagen"' ERR

SERVER="root@beispiel.de"
SCHLUESSEL="$HOME/.ssh/backup_server"
ZIEL="$HOME/backup/server"

mkdir -p "$ZIEL"

# Dateien vom Server holen
for ORDNER in /var/www /etc/nginx /etc/letsencrypt /etc/ssh/sshd_config.d /etc/fail2ban/jail.local; do
    rsync -az -e "ssh -i $SCHLUESSEL" "$SERVER:$ORDNER" "$ZIEL/"
done

# Datenbank mit Datum im Dateinamen sichern
DATEI="$ZIEL/beispiel-$(date +%F).sql"
ssh -i "$SCHLUESSEL" "$SERVER" "sudo -u postgres pg_dump beispiel" > "$DATEI"

# Prüfen: Ist die Datenbank-Sicherung vollständig?
if ! grep -q "PostgreSQL database dump complete" "$DATEI"; then
    mv "$DATEI" "$DATEI.fehlerhaft"
    fehler "Datenbank-Sicherung unvollständig"
fi

# Prüfen: Sind wichtige Dateien im Backup?
for PFAD in nginx/nginx.conf nginx/conf.d/start.conf letsencrypt/live/wissen-ahrensburg.de/fullchain.pem; do
    if [ ! -s "$ZIEL/$PFAD" ]; then
        fehler "$PFAD fehlt oder ist leer"
    fi
done

# Datenbank-Sicherungen löschen, die älter als 30 Tage sind
find "$ZIEL" -name "beispiel-*.sql" -mtime +30 -delete

echo "$(date): Backup erfolgreich"
```
`-e "ssh -i …"` sagt `rsync`, welchen Schlüssel es nehmen soll. `$(date +%F)` setzt das heutige Datum ein, zum Beispiel `2026-12-06`. So entsteht jeden Tag eine eigene Datei, und wir können auch auf ältere Stände zurückgreifen.

Das Skript prüft das Backup auch selbst:
* `pg_dump` schreibt als letzte Zeile `PostgreSQL database dump complete` in die Sicherung. Fehlt diese Zeile, ist die Sicherung abgebrochen. Das Skript benennt die Datei dann in `.fehlerhaft` um und bricht ab.
* `[ ! -s … ]` ist wahr, wenn eine Datei fehlt oder leer ist. So merken wir, wenn zum Beispiel die NGINX-Konfiguration oder das Zertifikat nicht mitgekommen ist.
* Alte Sicherungen löscht das Skript erst, wenn alle Prüfungen bestanden sind. Ein fehlerhaftes Backup verdrängt also keine guten.
* Jeder Lauf schreibt eine Zeile mit Datum, entweder `Backup erfolgreich` oder `FEHLER: …`.

**Benachrichtigung bei Fehlern:** Schlägt das Backup fehl, zeigt das Skript eine Meldung auf dem Desktop an. Das erledigt die Funktion `fehler`. Sie schreibt den Fehler ins Protokoll, zeigt ihn mit `notify-send` an und bricht das Skript ab.
* `trap '…' ERR` ruft `fehler` auch dann auf, wenn ein Befehl wie `rsync` oder `ssh` scheitert, zum Beispiel weil der Server nicht erreichbar ist. `$LINENO` ist die Zeile im Skript, in der es passiert ist.
* `-u critical` sorgt dafür, dass die Meldung nicht von selbst verschwindet.
* `cron` läuft ohne Verbindung zum Desktop. Die Zeile mit `DBUS_SESSION_BUS_ADDRESS` sagt `notify-send`, wo die Desktop-Sitzung des Benutzers zu finden ist.

`notify-send` gehört unter Ubuntu zum Paket `libnotify-bin`. Fehlt es, installieren wir es:
```bash
sudo apt install libnotify-bin
```
Ob die Meldung ankommt, testen wir einmal von Hand:
```bash
notify-send -u critical "Backup fehlgeschlagen" "Test"
```
Die Meldung erscheint nur, wenn wir zu der Zeit am Rechner angemeldet sind. Läuft das Backup gar nicht, weil der Rechner aus war, gibt es auch keine Meldung. Ein Blick ins Protokoll lohnt sich deshalb trotzdem ab und zu.

Wir machen das Skript ausführbar und testen es einmal von Hand:
```bash
chmod +x ~/backup/server-backup.sh
~/backup/server-backup.sh
```

**cron einrichten:** Wir öffnen die Liste der geplanten Aufgaben:
```bash
crontab -e
```
Am Ende fügen wir diese Zeile ein:
```
0 3 * * * $HOME/backup/server-backup.sh >> $HOME/backup/backup.log 2>&1
```
Die fünf Felder am Anfang bedeuten: Minute, Stunde, Tag im Monat, Monat, Wochentag. `0 3 * * *` heißt also: jeden Tag um 3:00 Uhr. `>> $HOME/backup/backup.log 2>&1` schreibt alle Meldungen und Fehler in die Datei backup.log. Dort sehen wir nach, ob das Backup geklappt hat. Die letzten Einträge zeigt:
```bash
tail ~/backup/backup.log
```

## Laufzeit des Zertifikats überwachen
Zertifikate von Let's Encrypt gelten nur eine begrenzte Zeit. Unser Wildcard-Zertifikat haben wir mit `--manual` über einen DNS-Eintrag geholt. Certbot kann es deshalb nicht von selbst erneuern. Läuft es ab, zeigen Browser eine Warnung und die Website ist praktisch nicht mehr erreichbar. Wir lassen uns deshalb rechtzeitig warnen.

### Laufzeit von Hand ansehen
Auf dem Server zeigt Certbot alle Zertifikate mit Ablaufdatum und den verbleibenden Tagen an:
```
sudo certbot certificates
```
Vom eigenen Rechner aus fragen wir das Zertifikat ab, das die Website gerade ausliefert:
```bash
echo | openssl s_client -connect wissen-ahrensburg.de:443 -servername wissen-ahrensburg.de 2>/dev/null | openssl x509 -noout -enddate
```
Die Ausgabe `notAfter=…` ist das Ablaufdatum. `openssl s_client` baut eine Verbindung zur Website auf. `openssl x509` liest daraus das Zertifikat.

### Automatisch warnen
Ein kleines Skript auf dem **eigenen Rechner** prüft jeden Tag, ob das Zertifikat in den nächsten 14 Tagen abläuft. Wenn ja, zeigt es eine Meldung auf dem Desktop, so wie das Backup-Skript.
```bash
nano ~/backup/zertifikat-pruefen.sh
```
In die Datei geben wir folgenden Text ein:
```bash
#!/bin/bash
# Damit cron Meldungen auf dem Desktop anzeigen kann
export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus"

DOMAIN="wissen-ahrensburg.de"
TAGE=14

# -checkend: Läuft das Zertifikat in den nächsten Sekunden ab?
if echo | openssl s_client -connect "$DOMAIN:443" -servername "$DOMAIN" 2>/dev/null \
     | openssl x509 -noout -checkend $((TAGE * 86400)); then
    echo "$(date): Zertifikat gilt noch mindestens $TAGE Tage"
else
    echo "$(date): WARNUNG: Zertifikat läuft bald ab oder ist nicht abrufbar"
    notify-send -u critical "Zertifikat prüfen" "$DOMAIN: läuft in weniger als $TAGE Tagen ab oder ist nicht abrufbar"
fi
```
`-checkend` erwartet Sekunden. Ein Tag hat 86400 Sekunden, `$((TAGE * 86400))` rechnet die 14 Tage um. Gilt das Zertifikat noch länger, endet `openssl` ohne Fehler, sonst mit Fehler. Auch wenn die Website gar nicht erreichbar ist, gibt es eine Warnung. Der `\` am Zeilenende bedeutet, dass der Befehl in der nächsten Zeile weitergeht.

Wir machen das Skript ausführbar, testen es und tragen es mit `crontab -e` ein:
```bash
chmod +x ~/backup/zertifikat-pruefen.sh
~/backup/zertifikat-pruefen.sh
crontab -e
```
Diese Zeile prüft jeden Tag um 9:00 Uhr:
```
0 9 * * * $HOME/backup/zertifikat-pruefen.sh >> $HOME/backup/zertifikat.log 2>&1
```

### Zertifikat erneuern
Kommt die Warnung, erneuern wir das Zertifikat auf dem Server mit demselben Befehl wie bei der Einrichtung. Certbot fragt dann wieder nach einem neuen TXT-Eintrag im DNS:
```
sudo certbot certonly --manual --preferred-challenges dns --cert-name wissen-ahrensburg.de -d wissen-ahrensburg.de -d '*.wissen-ahrensburg.de'
```
Danach laden wir NGINX neu, damit es das neue Zertifikat ausliefert:
```
sudo systemctl reload nginx
```

### Automatisch erneuern mit DNS-Plugin
Bequemer ist es, wenn Certbot den TXT-Eintrag selbst setzt. Dafür gibt es DNS-Plugins. Ein Plugin meldet sich über eine Schnittstelle (API) beim DNS-Anbieter an, legt den TXT-Eintrag an und löscht ihn danach wieder. Dann erneuert Certbot auch ein Wildcard-Zertifikat ohne uns.

**Voraussetzung:** Der Anbieter, bei dem die DNS-Einträge der Domain liegen, muss eine solche API anbieten, und es muss ein Plugin dafür geben. Das fragen wir beim Anbieter nach. In den folgenden Befehlen steht `ANBIETER` als Platzhalter für den Namen des Plugins.

**Plugin installieren:** Weil wir Certbot als Snap installiert haben, installieren wir auch das Plugin als Snap. Mit dem ersten Befehl erlauben wir Plugins, mit denselben Rechten wie Certbot zu laufen:
```
sudo snap set certbot trust-plugin-with-root=ok
sudo snap install certbot-dns-ANBIETER
```
**Zugangsdaten hinterlegen:** Das Plugin braucht die Zugangsdaten zur API des Anbieters. Wir legen sie in einer Datei ab, die nur `root` lesen darf:
```
sudo mkdir -p /root/.secrets/certbot
sudo nano /root/.secrets/certbot/ANBIETER.ini
sudo chmod 600 /root/.secrets/certbot/ANBIETER.ini
```
Was genau in die Datei gehört, zum Beispiel ein API-Schlüssel, steht in der Anleitung des jeweiligen Plugins. Mit diesen Zugangsdaten kann man die DNS-Einträge der Domain ändern. Sie gehören deshalb nicht in Git und nicht in ein ungeschütztes Backup.

**Zertifikat einmal mit dem Plugin holen:** Statt `--manual` geben wir das Plugin und die Datei mit den Zugangsdaten an:
```
sudo certbot certonly --dns-ANBIETER --dns-ANBIETER-credentials /root/.secrets/certbot/ANBIETER.ini --cert-name wissen-ahrensburg.de -d wissen-ahrensburg.de -d '*.wissen-ahrensburg.de'
```
Certbot merkt sich dabei, dass dieses Zertifikat mit dem Plugin erneuert wird. Manche Plugins von anderen Entwicklern verwenden etwas andere Optionen. Auch das steht in ihrer Anleitung.

**NGINX nach jeder Erneuerung neu laden:** Certbot führt Skripte im Ordner /etc/letsencrypt/renewal-hooks/deploy nach jeder erfolgreichen Erneuerung aus. Dort legen wir ein Skript an:
```
sudo nano /etc/letsencrypt/renewal-hooks/deploy/nginx-neu-laden.sh
```
In die Datei geben wir folgenden Text ein:
```bash
#!/bin/bash
systemctl reload nginx
```
Und machen es ausführbar:
```
sudo chmod +x /etc/letsencrypt/renewal-hooks/deploy/nginx-neu-laden.sh
```
**Erneuerung testen:** Mit `--dry-run` spielt Certbot die Erneuerung gegen einen Testserver durch, ohne das echte Zertifikat zu ändern:
```
sudo certbot renew --dry-run
```
Läuft der Test durch, erneuert Certbot das Zertifikat künftig selbst. Den Zeitplan dafür legt die Snap-Installation automatisch an. Wir sehen ihn mit:
```
systemctl list-timers
```
Das Skript zur Überwachung der Laufzeit lassen wir trotzdem laufen. Es warnt uns, falls die automatische Erneuerung einmal scheitert.

**Wenn der Anbieter keine API hat:** Let's Encrypt folgt bei der Prüfung auch CNAME-Einträgen. Man kann deshalb nur den Eintrag `_acme-challenge.wissen-ahrensburg.de` per CNAME an einen anderen DNS-Anbieter mit API weiterleiten und dort das Plugin verwenden. Die übrigen DNS-Einträge bleiben beim bisherigen Anbieter.

## Weiterführende Links

- [Ubuntu Server: Pakete installieren und verwalten](https://ubuntu.com/server/docs/how-to/software/package-management/): Erklärt `apt update` und `apt upgrade`.

Die folgenden Seiten gehören zur offiziellen NGINX-Dokumentation und sind auf Englisch:

- [Beginner’s Guide](https://nginx.org/en/docs/beginners_guide.html): Einstieg in NGINX mit Aufbau der Konfiguration und Neuladen.
- [How nginx processes a request](https://nginx.org/en/docs/http/request_processing.html): Wie NGINX entscheidet, welcher `server`-Block eine Anfrage beantwortet.
- [Server names](https://nginx.org/en/docs/http/server_names.html): `server_name` mit genauen Namen und Stern und in welcher Reihenfolge sie gelten.
- [Configuring HTTPS servers](https://nginx.org/en/docs/http/configuring_https_servers.html): HTTPS-Server und Zertifikate einrichten.
- [return](https://nginx.org/en/docs/http/ngx_http_rewrite_module.html#return): Die Anweisung für die Weiterleitungen mit `return 301`.
- [access_log](https://nginx.org/en/docs/http/ngx_http_log_module.html#access_log): Zugriffsprotokolle einstellen und mit `off` abschalten.
- [error_log](https://nginx.org/en/docs/ngx_core_module.html#error_log): Fehlerprotokoll und seine Stufen wie `crit`.

Zu PostgreSQL, ebenfalls auf Englisch:

- [Ubuntu Server: PostgreSQL installieren und einrichten](https://ubuntu.com/server/docs/how-to/databases/install-postgresql): Installation, Zugriff und Einstellungen unter Ubuntu.
- [PostgreSQL: CREATE ROLE](https://www.postgresql.org/docs/current/sql-createrole.html): Datenbankbenutzer anlegen.
- [PostgreSQL: CREATE DATABASE](https://www.postgresql.org/docs/current/sql-createdatabase.html): Datenbank anlegen.
- [PostgreSQL: Connections and Authentication](https://www.postgresql.org/docs/current/runtime-config-connection.html): Einstellungen wie `listen_addresses`.
- [PostgreSQL: SQL Dump](https://www.postgresql.org/docs/current/backup-dump.html): Datenbank mit `pg_dump` sichern und zurückspielen.

Zur Firewall und zu SSH, ebenfalls auf Englisch:

- [Ubuntu Server: Firewall](https://ubuntu.com/server/docs/how-to/security/firewalls): `ufw` einrichten, Regeln anlegen und prüfen.
- [Ubuntu Server: OpenSSH server](https://ubuntu.com/server/docs/how-to/security/openssh-server): SSH-Schlüssel und Einstellungen in sshd_config.d.
- [fail2ban auf GitHub](https://github.com/fail2ban/fail2ban): Quellcode und Dokumentation von `fail2ban`.

Zu automatischen Updates, ebenfalls auf Englisch:

- [Ubuntu Server: Automatic updates](https://ubuntu.com/server/docs/how-to/software/automatic-updates): Einstellungen von `unattended-upgrades`, Neustart und Testlauf.

Zu Backups, ebenfalls auf Englisch:

- [rsync-Handbuch](https://download.samba.org/pub/rsync/rsync.1): Alle Optionen von `rsync`, auch zum Schrägstrich am Quellordner.
- [crontab (Ubuntu-Handbuch)](https://manpages.ubuntu.com/manpages/noble/man5/crontab.5.html): Aufbau der Zeilen in der crontab.

Zum Zertifikat, ebenfalls auf Englisch:

- [Certbot: Managing certificates](https://eff-certbot.readthedocs.io/en/stable/using.html#managing-certificates): Zertifikate mit `certbot certificates` anzeigen.
- [openssl-x509](https://docs.openssl.org/master/man1/openssl-x509/): Optionen wie `-enddate` und `-checkend`.
- [Certbot: Anleitung für Wildcard-Zertifikate mit Snap](https://certbot.eff.org/instructions?ws=nginx&os=snap&tab=wildcard): DNS-Plugin installieren und automatische Erneuerung testen.
- [Certbot: Third-party plugins](https://eff-certbot.readthedocs.io/en/stable/using.html#third-party-plugins): Liste von DNS-Plugins anderer Entwickler.
- [Let's Encrypt: Challenge Types](https://letsencrypt.org/docs/challenge-types/): Die DNS-Prüfung und das Weiterleiten per CNAME.
