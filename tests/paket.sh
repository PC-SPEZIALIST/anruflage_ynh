#!/bin/bash
# Prüft scripts/config und conf/ mit nachgebildetem YunoHost und einem erfundenen App-Repo. Braucht kein YunoHost.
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
sed -i "s|^source /usr/share/yunohost/helpers|source ${HELFER:-$paket/tests/helfer.sh}|" "$t/paket/scripts/config"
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
cat > "$t/bin/yunohost" <<'SH'
#!/bin/bash
case "$1 $2 $3" in
    "domain list "*) echo '{"domains": ["haupt.example.com", "anruflage.example.com", "neu.example.com"]}' ;;
    "domain url-available haupt.example.com") echo false ;;
    "domain url-available "*) echo true ;;
    *) echo "yunohost $*" >> "$EINSTELLUNGEN" ;;
esac
SH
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
felder+=$'\nplacetel_token|password|null\ndocbee_url|string|null\ndocbee_token|password|null\nadresse|select|null'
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

# Webseite. Mit den echten Helfern entfällt das, sie schreiben nach /etc/nginx.
if [ -z "${HELFER:-}" ]; then
    : > "$EINSTELLUNGEN"
    config show
    pruefe "Domain: keine Vorauswahl" 0 $'value: "keine"\n  choices: ["keine","haupt.example.com","anruflage.example.com","neu.example.com"]'
    config apply adresse=anruflage.example.com
    pruefe "Domain ohne Webseite wird abgelehnt" 0 "UNGUELTIG adresse: Die Anruflage hat hier noch keine Webseite"
    mkdir -p "$t/quelle/public/assets"
    touch "$t/quelle/public/index.php" "$t/quelle/public/assets/a.css"
    version v0.12.0 0
    (umask 0077 && config aktualisieren && pruefe "Version mit Webseite" 0 "v0.12.0 ist eingespielt" && [ "$fehler" = 0 ]) || fehler=$((fehler + 1))
    aus=$(cd "$t/app" && stat -c '%A %n' . code/public/assets code/public/assets/a.css) code=0
    pruefe "Webserver kommt durch den Ordner, ohne ihn zu lesen" 0 "drwxr-x--x ."
    pruefe "Webserver liest die Bilder" 0 "r-- code/public/assets/a.css"
    pruefe "Webserver öffnet den Bilderordner" 0 "r-x code/public/assets"
    config apply adresse=haupt.example.com
    pruefe "Belegte Domain wird abgelehnt" 0 "UNGUELTIG adresse: Die Domain ist nicht frei"
    config apply adresse=keine
    config apply domain=anruflage.example.com adresse=anruflage.example.com
    aus=$(cat "$EINSTELLUNGEN")
    pruefe "Abgelehnt oder unverändert: Nichts passiert" 0 "!example.com"
    config apply adresse=anruflage.example.com
    aus=$(grep -v -- --key= "$EINSTELLUNGEN")
    pruefe "Erst die Anmeldung, dann die Webseite" 0 $'berechtigung --permission=main --url=/ --auth_header=true\nyunohost user permission update '"$app"$' --show_tile True\nöffnen anruflage.example.com/'
    aus=$(cat "$EINSTELLUNGEN")
    pruefe "Kein Passwort an die App" 0 "--key=auth_header --value=basic-without-password"
    : > "$EINSTELLUNGEN"
    config apply domain=anruflage.example.com adresse=neu.example.com
    aus=$(sed '1q' "$EINSTELLUNGEN")$'\n'$(tail -n 1 "$EINSTELLUNGEN")
    pruefe "Wechsel: alte Domain zuerst zu, neue zuletzt auf" 0 $'schließen anruflage.example.com\nöffnen neu.example.com/'
    config show domain=anruflage.example.com
    pruefe "Mit Domain gibt es „keine“ nicht mehr" 0 '!"keine"'
fi
geheim=$t/geheim datenbank=/daten/a.sqlite php "$t/paket/conf/konfig.php" setzen datenbank
aus=$(lokal; php -r 'echo (require $argv[1])["datenbank"];' "$t/geheim/lokal.php") code=0
pruefe "Ort der Datenbank eintragen lässt die Schlüssel stehen" 0 "$erwartet/daten/a.sqlite"
config apply docbee_url=https://firma.docbee.com
aus=$(php -r 'echo (require $argv[1])["datenbank"];' "$t/geheim/lokal.php")
pruefe "Zugangsdaten speichern lässt die Datenbank stehen" 0 /daten/a.sqlite

if [ "$fehler" = 0 ]; then echo "Alle Tests bestanden."; else echo "$fehler Fehler."; exit 1; fi
