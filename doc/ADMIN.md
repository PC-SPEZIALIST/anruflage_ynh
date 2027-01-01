Everything is in the configuration of the app, in German. Green means complete, yellow incomplete, red failed. The domain is chosen under **Webseite**, access requires a YunoHost login.

Credentials and the deploy key are in `/etc/__APP__`, calls and notes in `__DATA_DIR__/__APP__.sqlite`. Backups contain all of them in clear text. Errors while fetching calls: `journalctl -t __APP__`

Update this package with `yunohost app upgrade __APP__ -u https://github.com/PC-SPEZIALIST/anruflage_ynh`
