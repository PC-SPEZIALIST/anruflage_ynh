#!/bin/bash
# Läuft als eigener Dienst im Hintergrund, gestartet über „Messen“ in den Einstellungen der App.
# Root legt nur die Ausgabe ab, das Skript selbst führt der App-Benutzer aus.
# Aufruf: messen.sh APP INSTALLATIONSORDNER GEHEIMORDNER PHP WOCHEN
cd "$2/messung" || exit 1
timeout 2h runuser -u "$1" -- "$4" "$2/code/bin/messen.php" "--wochen=$5" "--config=$3/lokal.php" > ausgabe 2>&1
echo $? > code
