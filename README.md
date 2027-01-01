# Anruflage für YunoHost

Installiert die Anruflage, ein internes Werkzeug von PC-SPEZIALIST Hannover, als App auf einem YunoHost-Server. Die Webseite zeigt dem Team verpasste Anrufe als gemeinsame Liste, erreichbar nur nach Anmeldung bei YunoHost. In der YunoHost-Verwaltung misst die App außerdem verpasste Anrufe und Rückrufe.

**Dieses Repo enthält nur die Installation.** Der Code der Anruflage liegt in einem privaten Repo. Der Server holt ihn mit einem eigenen Deploy Key, ohne Zugriff darauf ist die App nicht nutzbar.

## Installieren

Nötig sind YunoHost ab 12.1.17 und Verwaltungsrechte im Repo der Anruflage. Dort muss es ein Release ab `v0.2.0` auf `main` geben. Für die Webseite braucht es eine eigene Domain wie `anruflage.example.com`, in YunoHost unter **Domains** mit Zertifikat angelegt.

1. In der YunoHost-Verwaltung unter **Applikationen, Installieren** ganz unten **Benutzerdefinierte Applikation installieren** wählen und `https://github.com/PC-SPEZIALIST/anruflage_ynh` eintragen. Bei der Frage nach der Domain die eigene Domain wählen, vorausgewählt ist die Hauptdomain des Servers.
2. Den angezeigten Deploy Key in GitHub im Repo der Anruflage unter **Settings, Deploy keys, Add deploy key** eintragen. „Allow write access“ bleibt aus.
3. In den Einstellungen der App auf **Neueste Version holen** klicken.
4. Unter **Zugangsdaten** Placetel und DocBee eintragen und speichern.

Bis Schritt 3 zeigt die Domain nach der Anmeldung nur einen Hinweis. Alles Weitere steht in [doc/ADMIN_de.md](doc/ADMIN_de.md), nach der Installation auch in der App.

## Neu installieren

Anrufe und Notizen bleiben erhalten, wenn beim Löschen das Häkchen für das Datenverzeichnis **nicht** gesetzt wird. Die neue Installation übernimmt sie. Zugangsdaten, Deploy Key, die letzte Messung und Einschränkungen beim Zugriff gehen verloren. Zugriff haben danach wieder alle YunoHost-Benutzer.

Zwischen Löschen und neuer Einrichtung läuft die Löschfrist nicht. Soll die App dauerhaft weg, das Häkchen setzen, sonst bleiben Anrufe und Notizen auf dem Server.

1. Die Zugangsdaten für Placetel und DocBee bereitlegen, die App zeigt gespeicherte Schlüssel nicht an.
2. Unter **Datensicherung** die Anruflage sichern.
3. In der App ganz unten **Deinstallieren** wählen, das Häkchen nicht setzen.
4. Den alten Deploy Key in GitHub löschen und wie oben neu installieren.

## Ältere Installationen aktualisieren

Der Befehl steht in [doc/ADMIN_de.md](doc/ADMIN_de.md). Domain, Zugangsdaten und Deploy Key bleiben. Ohne gewählte Domain bricht YunoHost die Aktualisierung ab, die App bleibt dabei unverändert. Dann zuerst in den Einstellungen unter **Webseite** die Domain wählen. Fehlt dieses Feld (Paket 0.1), die App neu installieren.

## Entwickeln

```bash
tests/paket.sh
```

Der Test braucht weder YunoHost noch den Code der Anruflage. Keine Schlüssel, Kundendaten oder Teile der Anruflage in dieses Repo aufnehmen, es ist öffentlich.

## Lizenz

Es ist noch keine Lizenz festgelegt. Bis dahin sind alle Rechte vorbehalten.
