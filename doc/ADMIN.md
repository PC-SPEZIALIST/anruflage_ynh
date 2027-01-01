Everything is in the configuration of the app, in German. Green means complete, yellow incomplete, red failed. Access requires a YunoHost login. To move the app to another domain, use **Move the app to a different URL** under **Operations** and leave the path empty.

Credentials and the deploy key are in `/etc/__APP__`, calls and notes in `__DATA_DIR__/__APP__.sqlite`. If the app is removed without deleting its data, the database stays, readable only by root, and **old entries are no longer deleted** until the app is set up again and fetches calls, or someone deletes `__DATA_DIR__` as root. Backups contain all of them in clear text. Errors while fetching calls: `journalctl -t __APP__`

Update this package with `yunohost app upgrade __APP__ -u https://github.com/PC-SPEZIALIST/anruflage_ynh`
