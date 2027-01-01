### Messen

- Die Messung läuft im Hintergrund, höchstens zwei Stunden. „Ergebnis anzeigen“ lädt den Stand neu.
- **Grün:** vollständig. **Gelb:** UNVOLLSTÄNDIG, es fehlen Daten. **Rot:** Fehler oder Abbruch, es gibt kein gültiges Ergebnis.
- Es zählt nur diese farbige Meldung. „Action starten successful“ im Verlauf heißt nur, dass der Knopf funktioniert hat.

### Zugangsdaten

- Ein leeres Feld lässt den gespeicherten Schlüssel stehen. Entfernt werden die Schlüssel mit der App.
- YunoHost prüft Schlüssel wie Passwörter. Lehnt es einen ab, liegt das an der eingestellten Passwortstärke für Benutzer.

### Wo was liegt

- Code: `__INSTALL_DIR__/code`, letztes Ergebnis: `__INSTALL_DIR__/messung`
- Zugangsdaten und Deploy Key: `/etc/__APP__`. Die Sicherung von YunoHost enthält beides **im Klartext**.

### Updates

- **Anruflage:** über „Neueste Version holen“. Eine neue Version ersetzt die alte erst, wenn ihre Tests auf dem Server bestehen.
- **Dieses Paket:** `yunohost app upgrade __APP__ -u https://github.com/PC-SPEZIALIST/anruflage_ynh`

Beim Entfernen der App den Deploy Key auch in GitHub löschen.
