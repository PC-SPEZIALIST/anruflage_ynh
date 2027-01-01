# Anruflage für YunoHost

Installiert die Anruflage, ein internes Werkzeug von PC-SPEZIALIST Hannover, als App auf einem YunoHost-Server. Die Webseite zeigt dem Team verpasste Anrufe als gemeinsame Liste, erreichbar nur nach Anmeldung bei YunoHost. In der YunoHost-Verwaltung misst die App außerdem verpasste Anrufe und Rückrufe.

**Dieses Repo enthält nur die Installation.** Der Code der Anruflage liegt in einem privaten Repo. Der Server holt ihn mit einem eigenen Deploy Key, ohne Zugriff darauf ist die App nicht nutzbar.

## Installieren

Nötig sind YunoHost ab 12.1.17 und Verwaltungsrechte im Repo der Anruflage. Dort muss es ein Release ab `v0.2.0` auf `main` geben. Für die Webseite braucht es eine eigene Domain wie `anruflage.example.com`, in YunoHost unter **Domains** mit Zertifikat angelegt.

1. In der YunoHost-Verwaltung unter **Applikationen, Installieren** ganz unten **Benutzerdefinierte Applikation installieren** wählen und `https://github.com/PC-SPEZIALIST/anruflage_ynh` eintragen.
2. Den angezeigten Deploy Key in GitHub im Repo der Anruflage unter **Settings, Deploy keys, Add deploy key** eintragen. „Allow write access“ bleibt aus.
3. In den Einstellungen der App auf **Neueste Version holen** klicken.
4. Unter **Zugangsdaten** Placetel und DocBee eintragen und speichern.
5. Unter **Webseite** die Domain wählen und speichern.

Eine Installation ohne Domain (Paket 0.1) wird mit dem Befehl aus [doc/ADMIN_de.md](doc/ADMIN_de.md) aktualisiert. Danach sind nur Schritt 3 und 5 nötig, Zugangsdaten und Deploy Key bleiben.

Alles Weitere steht in [doc/ADMIN_de.md](doc/ADMIN_de.md), nach der Installation auch in der App.

## Entwickeln

```bash
tests/paket.sh
```

Der Test braucht weder YunoHost noch den Code der Anruflage. Keine Schlüssel, Kundendaten oder Teile der Anruflage in dieses Repo aufnehmen, es ist öffentlich.

## Lizenz

Es ist noch keine Lizenz festgelegt. Bis dahin sind alle Rechte vorbehalten.
