#!/bin/bash
# Prüft scripts/ und conf/ mit nachgebildetem YunoHost und einem erfundenen App-Repo. Braucht nginx, aber kein YunoHost.
# Mit HELFER=/pfad/zu/helpers laufen statt des Nachbaus die echten Helfer von YunoHost.
set -euo pipefail
paket=$(cd "$(dirname "$0")/.." && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
app=$(id -gn) install_dir=$t/app EINSTELLUNGEN=$t/einstellungen YNH_APP_BASEDIR=$t/paket
export app install_dir EINSTELLUNGEN YNH_APP_BASEDIR
mkdir -p "$t/bin" "$t/geheim" "$t/app"
cp -R "$paket" "$t/paket"
sed -i "s|^source /usr/share/yunohost/helpers|source ${HELFER:-$paket/tests/helfer.sh}|" "$t"/paket/scripts/*
sed -i "s|geheim=/etc/\$app|geheim=$t/geheim|" "$t/paket/scripts/_common.sh"
sed -i "s|git@github.com:PC-SPEZIALIST/Anruflage.git|$t/quelle|" "$t/paket/conf/version-holen.sh"
echo "ssh-ed25519 OEFFENTLICH" > "$t/geheim/deploy_ed25519.pub"
touch "$t/geheim/deploy_ed25519"

# Nachbau der Systembefehle. „haengt“ spielt einen Dienst, der nicht fertig wird, „laeuft“ zeigt ihn an.
printf '#!/bin/bash\nexit 0\n' > "$t/bin/chown"
printf '#!/bin/bash\n[ -e "%s/laeuft" ]\n' "$t" > "$t/bin/systemctl"
printf '#!/bin/bash\nshift 3\nexec "$@"\n' > "$t/bin/runuser"
printf '#!/bin/bash\necho "$*" >> "%s/aufrufe"\n[ -e "%s/haengt" ] && exec touch "%s/laeuft"\nshift 3\nexec "$@"\n' "$t" "$t" "$t" > "$t/bin/systemd-run"
printf '#!/bin/bash\nexit 0\n' > "$t/bin/sleep"
printf '#!/bin/bash\necho "yunohost $*" >> "$EINSTELLUNGEN"\n' > "$t/bin/yunohost"
chmod +x "$t"/bin/*
ln -s "$(command -v php)" "$t/bin/php8.4"
export PATH=$t/bin:$PATH

fehler=0
# Name, erwarteter Code, erwarteter Text ('!' davor: darf nicht vorkommen)
pruefe() {
    local ok=1
    if [ "$code" != "$2" ]; then ok=0; fi
    if [[ $3 == !* ]]; then if [[ $aus == *"${3#!}"* ]]; then ok=0; fi; elif [[ $aus != *"$3"* ]]; then ok=0; fi
    if [ "$ok" = 1 ]; then echo "ok      $1"; else
        echo "FEHLER  $1: Code $code, Ausgabe: $aus"
        fehler=$((fehler + 1))
    fi
}
config() { # Aktion, danach Felder als NAME=WERT
    local aktion=$1
    shift
    code=0
    : > "$t/rueckgabe"
    aus=$(cd "$t/paket/scripts" && env YNH_STDRETURN="$t/rueckgabe" YNH_STDINFO=1 YNH_HELPERS_VERSION=2.1 BASH_XTRACEFD=7 \
        YNH_APP_CONFIG_PANEL_OPTIONS_TYPES_AND_BINDS="$felder" "$@" bash -x ./config "$aktion" 7>&1 2>&1) || code=$?
    aus+=$(cat "$t/rueckgabe")
}
felder=$'zustand|alert|null\ndeploy_schluessel|text|null\nmessung_stand|alert|null\nmessung_ausgabe|markdown|null'
felder+=$'\nplacetel_token|password|null\ndocbee_url|string|null\ndocbee_token|password|null'
version() { # Tag, Code der Tests
    printf '<?php echo "Testausgabe\\n"; exit(%s);' "$2" > "$t/quelle/tests/run.php"
    git -C "$t/quelle" add -A
    git -C "$t/quelle" commit -q --allow-empty -m "$1"
    git -C "$t/quelle" tag "$1"
}

config show
pruefe "Ohne Code: Hinweis" 0 "Der Code fehlt noch"
pruefe "Deploy Key wird angezeigt" 0 "ssh-ed25519 OEFFENTLICH"
config starten wochen=4
pruefe "Ohne Code keine Messung" 1 "fehlt noch"
config aktualisieren
pruefe "Ohne Zugang: verständliche Meldung" 1 "Ist der Deploy Key eingetragen?"

git init -q -b main "$t/quelle"
mkdir "$t/quelle/bin" "$t/quelle/tests"
# Spielt bin/messen.php: Ende und Ausgabe stehen in der Datei „spiel“.
cat > "$t/quelle/bin/messen.php" <<PHP
<?php
\$zugang = (require substr(\$argv[2], 9))['zugang'];
\$ende = (int) file_get_contents('$t/spiel');
if (\$ende !== 1) echo "Gesamt 11 <b>\$argv[1]</b>\n";
if (\$ende !== 0) fwrite(STDERR, "Grund auf stderr\n");
exit(\$ende);
PHP
git -C "$t/quelle" add -A && git -C "$t/quelle" commit -qm start
config aktualisieren
pruefe "Ohne Release: verständliche Meldung" 1 "noch keine Version"
version v0.9.0 0
version v0.10.0 0
git -C "$t/quelle" tag v9.0.0-beta
config aktualisieren
pruefe "Höchste fertige Version" 0 "v0.10.0 ist eingespielt"
version v0.11.0 1
config aktualisieren
pruefe "Rote Tests: Grund" 1 "Testausgabe"
config show
pruefe "Rote Tests: bisheriger Stand bleibt" 0 "Es läuft v0.10.0"
pruefe "Deploy Key verschwindet" 0 "visible: false"
pruefe "Noch nicht gemessen" 0 "noch nicht gemessen"

geheimnis='ab+cd/&%="$x\y'"'"
config apply placetel_token="$geheimnis" docbee_url=https://firma.docbee.com/ docbee_token=zweites-Geheimnis1
pruefe "Speichern klappt, Schlüssel nicht im Protokoll" 0 "!ab+cd"
pruefe "Zweiter Schlüssel auch nicht" 0 "!zweites"
lokal() { php -r '$z = (require $argv[1])["zugang"]; echo json_encode([$z["placetel"]["token"], $z["docbee"]["url"], $z["docbee"]["token"]], JSON_UNESCAPED_SLASHES);' "$t/geheim/lokal.php"; }
aus=$(lokal) code=0
erwartet='["ab+cd/&%=\"$x\\y'"'"'","https://firma.docbee.com","zweites-Geheimnis1"]'
pruefe "lokal.php enthält genau die Eingaben" 0 "$erwartet"
aus=$(stat -c %a "$t/geheim/lokal.php")
pruefe "Nur root und die App lesen lokal.php" 0 640
for leer in '' None; do
    config apply placetel_token="$leer" docbee_url=https://firma.docbee.com docbee_token="$leer"
    aus=$(lokal)
    pruefe "Leeres Passwortfeld („$leer“) lässt die Schlüssel stehen" 0 "$erwartet"
done
config show
pruefe "Schlüssel gehen nicht zurück" 0 "!ab+cd"
pruefe "Nur dass sie da sind" 0 "Gespeichert."
config apply docbee_url=http://firma.docbee.com
pruefe "Adresse ohne https wird abgelehnt" 0 "mit https"
config apply docbee_token='mit leer'
pruefe "Schlüssel mit Leerzeichen wird abgelehnt" 0 "enthält Leerzeichen"
aus=$(lokal)
pruefe "Abgelehntes ändert nichts" 0 "$erwartet"

for wochen in 0 13 x None '4;id'; do
    config starten wochen="$wochen"
    pruefe "Zeitraum „$wochen“ wird abgelehnt" 1 "1 bis 12"
done
echo 0 > "$t/spiel"
config starten wochen=12
pruefe "Code 0: vollständig" 0 "Vollständig. Messung vom"
config show
pruefe "Code 0: grün" 0 'style: "success"'
pruefe "Code 0: Zahlen ohne HTML" 0 "Gesamt 11 b--wochen=12/b"
echo 2 > "$t/spiel"
config starten wochen=4
pruefe "Code 2: Warnung" 0 "UNVOLLSTÄNDIG. Es fehlen Daten"
pruefe "Code 2: nicht als vollständig" 0 "!Vollständig."
config show
pruefe "Code 2: gelb" 0 'style: "warning"'
pruefe "Code 2: Zahlen sichtbar" 0 "Gesamt 11"
pruefe "Code 2: stderr sichtbar" 0 "Grund auf stderr"
echo 1 > "$t/spiel"
config starten wochen=4
pruefe "Code 1: Warnung mit Grund" 0 "Grund auf stderr"
config show
pruefe "Code 1: rot" 0 'style: "danger"'
pruefe "Code 1: keine alten Zahlen" 0 "!Gesamt"
echo 255 > "$t/spiel"
config starten wochen=4
config show
pruefe "Anderer Code: Abbruch" 0 "Abgebrochen (Code 255)"
rm "$t/app/messung/code"
config show
pruefe "Neustart während der Messung: Abbruch" 0 "Abgebrochen (Code unbekannt)"
echo 0 > "$t/app/messung/code"
: > "$t/app/messung/ausgabe"
config show
pruefe "Code 0 ohne Ausgabe ist kein Erfolg" 0 "ohne Ausgabe"

echo 0 > "$t/spiel"
config starten wochen=4
touch "$t/haengt"
config starten wochen=4
pruefe "Läuft nach gutem Lauf: noch kein Ergebnis" 0 "Es gibt noch kein Ergebnis"
config starten wochen=4
pruefe "Kein zweiter Lauf" 1 "läuft schon"
config aktualisieren
pruefe "Kein Update während der Messung" 1 "läuft eine Messung"
rm "$t/laeuft"
config show
pruefe "Abbruch nach gutem Lauf: kein Erfolg" 0 "Abgebrochen (Code unbekannt, ohne Ausgabe)"
pruefe "Abbruch nach gutem Lauf: keine alten Zahlen" 0 "!Gesamt"
aus=$(cat "$t/aufrufe") code=0
pruefe "Kein Schlüssel in der Prozessliste" 0 "!ab+cd"

# Webseite: nginx mit der echten conf/nginx.conf, als Anmeldung dient eine Kopfzeile.
mkdir "$t/nginx"
sed -e "s|__INSTALL_DIR__|$t/app|; s|__APP__|anruflage|g; s|unix:/var/run/php/.*;|unix:$t/nginx/php.sock;|" "$paket/conf/nginx.conf" > "$t/nginx/app.conf"
touch "$t/nginx/fastcgi_params_with_auth"
cat > "$t/nginx/nginx.conf" <<NGINX
error_log $t/nginx/fehler;
pid $t/nginx/pid;
events {}
http {
    access_log off;
    client_body_temp_path $t/nginx/a; proxy_temp_path $t/nginx/b; fastcgi_temp_path $t/nginx/c; uwsgi_temp_path $t/nginx/d; scgi_temp_path $t/nginx/e;
    server {
        listen unix:$t/nginx/web.sock;
        # Prüft wie die Anmeldung von YunoHost in der Zugriffsphase.
        auth_request /anmeldung;
        location = /anmeldung { internal; auth_request off; if (\$http_angemeldet != ja) { return 401; } return 204; }
        include $t/nginx/app.conf;
    }
}
NGINX
nginx -c "$t/nginx/nginx.conf"
trap 'kill "$(cat "$t/nginx/pid")"; rm -rf "$t"' EXIT
hole() { # Pfad, danach Optionen für curl
    aus=$(curl -s -w ' [%{http_code}]' --unix-socket "$t/nginx/web.sock" "http://test$1" "${@:2}") code=0
}
hole /
pruefe "Ohne Anmeldung auch kein Hinweis" 0 "[401]"
pruefe "Ohne Anmeldung kein Inhalt" 0 "!Anruflage"
for pfad in / /index.php; do
    hole "$pfad" -H 'angemeldet: ja'
    pruefe "Ohne Code: $pfad zeigt den Hinweis" 0 "Neueste Version holen"
    pruefe "Ohne Code: $pfad ist kein Fehler" 0 "[200]"
done
hole /bin/abrufen.php -H 'angemeldet: ja'
pruefe "Ohne Code: sonst nichts" 0 "[404]"
aus=$(cat "$t/nginx/fehler")
pruefe "Ohne Code: nichts im Fehlerprotokoll" 0 "!error"

mkdir -p "$t/quelle/public/assets"
echo '<?php // QUELLTEXT' > "$t/quelle/public/index.php"
echo bild > "$t/quelle/public/assets/a.css"
version v0.12.0 0
(umask 0077 && config aktualisieren && pruefe "Version mit Webseite" 0 "v0.12.0 ist eingespielt" && [ "$fehler" = 0 ]) || fehler=$((fehler + 1))
aus=$(cd "$t/app" && stat -c '%A %n' . code/public/assets code/public/assets/a.css) code=0
pruefe "Webserver kommt durch den Ordner, ohne ihn zu lesen" 0 "drwxr-x--x ."
pruefe "Webserver liest die Bilder" 0 "r-- code/public/assets/a.css"
pruefe "Webserver öffnet den Bilderordner" 0 "r-x code/public/assets"
hole / -H 'angemeldet: ja'
# Hier läuft kein PHP, deshalb 502. Der Aufruf geht also an PHP und nicht an den Hinweis.
pruefe "Mit Code: PHP übernimmt" 0 "[502]"
pruefe "Mit Code: kein Quelltext" 0 "!QUELLTEXT"
hole /assets/a.css -H 'angemeldet: ja'
pruefe "Mit Code: Bilder" 0 "bild"
hole /assets/a.css
pruefe "Bilder nur nach Anmeldung" 0 "[401]"
hole /gibtesnicht -H 'angemeldet: ja'
pruefe "Mit Code: Unbekanntes ohne Hinweis" 0 "[404]"

mkdir -m 700 "$t/fremd"
(umask 0077 && echo privat > "$t/fremd/datei")
mv "$t/quelle/public/assets" "$t/quelle/public/bilder"
ln -s "$t/fremd" "$t/quelle/public/assets"
version v0.13.0 0
config aktualisieren
pruefe "Symbolischer Link im Code: abgelehnt" 1 "v0.13.0 enthält symbolische Links"
aus=$(stat -c %a "$t/fremd" "$t/fremd/datei") code=0
pruefe "Symbolischer Link im Code: fremde Rechte bleiben" 0 $'700\n600'
config show
pruefe "Symbolischer Link im Code: bisheriger Stand bleibt" 0 "Es läuft v0.12.0"
printf '#!/bin/bash\nexit 1\n' > "$t/bin/find"
chmod +x "$t/bin/find"
config aktualisieren
pruefe "Prüfung auf Links scheitert: nichts eingespielt" 1 "!ist eingespielt"
rm "$t/bin/find"

# Mit den echten Helfern entfällt das, sie schreiben nach /etc.
if [ -z "${HELFER:-}" ]; then
    printf '#!/bin/bash\necho "$*" >> "%s/besitzer"\n' "$t" > "$t/bin/chown"
    for skript in install upgrade; do
        : > "$EINSTELLUNGEN"
        : > "$t/besitzer"
        code=0
        aus=$(cd "$t/paket/scripts" && data_dir=$t/daten bash -euo pipefail "./$skript" 2>&1) || code=$?
        aus+=$(tail -n 3 "$EINSTELLUNGEN")
        pruefe "$skript: erst die Anmeldung ohne Passwort, dann die Webseite" 0 $'--key=auth_header --value=basic-without-password\nyunohost app ssowatconf\nnginx öffnen'
        [ "$skript" = install ] || continue
        aus=$(cat "$t/besitzer")
        pruefe "install: vorhandene Daten gehören dem neuen App-Benutzer" 0 "-R $app:$app $t/daten/"
    done

    # Sichern, entfernen, wiederherstellen. Die Skripte laufen wie bei YunoHost im Ordner der Sicherung.
    mkdir -p "$t/sicherung/backup" "$t/daten"
    ln -s "$t/paket" "$t/sicherung/settings"
    cp -a "$t/geheim" "$t/sicherung/geheim"
    db=$t/daten/$app.sqlite
    sql() { php -r 'foreach ((new PDO("sqlite:$argv[1]"))->query($argv[2]) as $z) echo $z[0];' "$1" "$2"; }
    skript() { # Name, danach Variablen als NAME=WERT
        code=0
        aus=$(cd "$t/sicherung/backup" && env data_dir="$t/daten" domain=test php_version=8.4 "${@:2}" bash -euo pipefail "../settings/scripts/$1" 2>&1) || code=$?
    }
    sql "$db" "CREATE TABLE a (b)"
    sql "$db" "INSERT INTO a VALUES ('gesichert')"
    skript backup
    pruefe "backup: klappt" 0 ""
    aus=$(sql "$t/sicherung/backup/datenbank.sqlite" "SELECT b FROM a"; stat -c ' %a' "$t/sicherung/backup/datenbank.sqlite"; ls "$t/daten")
    pruefe "backup: vollständig und nur für root" 0 "gesichert 600"
    pruefe "backup: kein Abzug bleibt liegen" 0 "!sicherung.sqlite"

    cp "$t/sicherung/backup/datenbank.sqlite" "$t/gut"
    (umask 0777 && echo privat > "$t/gesperrt")
    : > "$t/leer"
    rm "$t/sicherung/backup/datenbank.sqlite"
    skript backup ERSATZ="$t/gesperrt"
    pruefe "backup: nicht lesbar, also keine Sicherung" 1 ""
    aus=$(stat -c %F "$t/sicherung/backup/datenbank.sqlite") code=0
    pruefe "backup: nie ein Link" 0 "!link"
    skript backup ERSATZ="$t/leer"
    pruefe "backup: leer ist kein Erfolg" 1 "ist leer"

    : > "$t/besitzer"
    chmod 750 "$t/daten"
    code=0
    aus=$(cd "$t/paket/scripts" && data_dir=$t/daten php_version=8.4 bash ./remove 2>&1) || code=$?
    aus=$(cat "$t/besitzer"; stat -c %a "$t/daten"; ls "$t/daten")
    pruefe "remove: Datenordner gehört root und ist gesperrt" 0 "root:root $t/daten"$'\n700\n'
    pruefe "remove: Daten bleiben" 0 "$app.sqlite"
    aus=$(cd "$t/paket/scripts" && php_version=8.4 bash ./remove 2>&1) || code=$?
    pruefe "remove: ohne Datenordner kein Fehler" 0 "!chown"

    rm "$t/sicherung/backup/datenbank.sqlite"
    ln -s "$t/gut" "$t/sicherung/backup/datenbank.sqlite"
    skript restore
    pruefe "restore: Link statt Datenbank abgelehnt" 1 "keine gewöhnliche Datei"
    rm "$t/sicherung/backup/datenbank.sqlite"
    cp "$t/gut" "$t/sicherung/backup/datenbank.sqlite"
    sql "$db" "UPDATE a SET b = 'neuer'"
    touch "$db-wal" "$db-shm" "$db-journal"
    cp -a "$t/sicherung/geheim" "$t/geheim"
    : > "$t/besitzer"
    skript restore
    pruefe "restore: klappt" 0 ""
    aus=$(ls "$t/daten"; sql "$db" "SELECT b FROM a"; cat "$t/besitzer")
    pruefe "restore: Stand der Sicherung" 0 "gesichert"
    for rest in wal shm journal; do pruefe "restore: kein altes -$rest" 0 "!sqlite-$rest"; done
    pruefe "restore: alles im Datenordner gehört dem App-Benutzer" 0 "-R $app:$app $t/daten/"
fi
geheim=$t/geheim datenbank=/daten/a.sqlite php "$t/paket/conf/konfig.php" setzen datenbank
aus=$(lokal; php -r 'echo (require $argv[1])["datenbank"];' "$t/geheim/lokal.php") code=0
pruefe "Ort der Datenbank eintragen lässt die Schlüssel stehen" 0 "$erwartet/daten/a.sqlite"
config apply docbee_url=https://firma.docbee.com
aus=$(php -r 'echo (require $argv[1])["datenbank"];' "$t/geheim/lokal.php")
pruefe "Zugangsdaten speichern lässt die Datenbank stehen" 0 /daten/a.sqlite

if [ "$fehler" = 0 ]; then echo "Alle Tests bestanden."; else echo "$fehler Fehler."; exit 1; fi
