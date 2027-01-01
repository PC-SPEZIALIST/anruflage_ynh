### Webseite

- Die Domain wird bei der Installation gewählt. Wechseln: auf dieser Seite unten bei **Handlungen** eine andere Domain wählen, das Feld für den Pfad leer lassen und **URL ändern** anklicken. Die Domain muss vorher in YunoHost angelegt sein und darf keine andere App haben.
- Solange der Code fehlt, zeigt die Domain nach der Anmeldung nur einen Hinweis.
- Zugriff gibt es nur nach Anmeldung, anfangs für alle YunoHost-Benutzer. Einschränken: **Benutzer, Gruppen und Berechtigungen**. Besucher lassen sich nicht freigeben.
- Der Server holt alle fünf Minuten neue Anrufe. Fehler stehen auf der Webseite und im Journal: `journalctl -t __APP__`

### Messen

- Die Messung läuft im Hintergrund, höchstens zwei Stunden. „Ergebnis anzeigen“ lädt den Stand neu.
- **Grün:** vollständig. **Gelb:** UNVOLLSTÄNDIG, es fehlen Daten. **Rot:** Fehler oder Abbruch, es gibt kein gültiges Ergebnis.
- Es zählt nur diese farbige Meldung. „Action starten successful“ im Verlauf heißt nur, dass der Knopf funktioniert hat.

### Zugangsdaten

- Ein leeres Feld lässt den gespeicherten Schlüssel stehen. Entfernt werden die Schlüssel mit der App.
- YunoHost prüft Schlüssel wie Passwörter. Lehnt es einen ab, liegt das an der eingestellten Passwortstärke für Benutzer.

### Wo was liegt

- Code: `__INSTALL_DIR__/code`, letztes Ergebnis: `__INSTALL_DIR__/messung`
- Zugangsdaten und Deploy Key: `/etc/__APP__`
- Datenbank mit Anrufen und Notizen: `__DATA_DIR__/__APP__.sqlite`. Beim Entfernen der App bleibt sie liegen, außer das Löschen der Daten wird mit ausgewählt. Dann kommt nur noch root an sie heran, eine neue Installation übernimmt sie. **Die Löschfrist läuft nach dem Entfernen nicht mehr:** Alles bleibt gespeichert, bis die App wieder eingerichtet ist und Anrufe abruft oder jemand `__DATA_DIR__` als root löscht.
- Die Sicherung von YunoHost enthält Schlüssel, Anrufe und Notizen **im Klartext**. Vor dem Wiederherstellen auf einem neuen Server dort zuerst die Domain anlegen.

### Updates

- **Anruflage:** über „Neueste Version holen“. Eine neue Version ersetzt die alte erst, wenn ihre Tests auf dem Server bestehen.
- **Dieses Paket:** `yunohost app upgrade __APP__ -u https://github.com/PC-SPEZIALIST/anruflage_ynh`. In der Verwaltung geht das nicht, weil die App nicht im Katalog von YunoHost steht.

Beim Entfernen der App gehen Zugangsdaten, Deploy Key und Einschränkungen beim Zugriff verloren. Den Deploy Key bitte auch in GitHub löschen.
