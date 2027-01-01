#!/bin/bash

# Deploy Key und lokal.php mit den Zugangsdaten. Liegt außerhalb des Codes und wird mitgesichert.
export geheim=/etc/$app app
php=php8.4
dienst=$app-messen
# Die Webseite nimmt nur kurze Formulare an.
php_upload_max_filesize=1M

rechte_setzen() {
    chown "root:$app" "$install_dir" "$geheim"
    # Der Webserver muss bis zu den Bildern der Webseite kommen, lesen darf er sonst nichts.
    chmod 751 "$install_dir"
    chmod 750 "$geheim"
    chown root:root "$geheim"/deploy_ed25519*
    chmod 600 "$geheim/deploy_ed25519"
    if [ -f "$geheim/lokal.php" ]; then
        chown "root:$app" "$geheim/lokal.php"
        chmod 640 "$geheim/lokal.php"
    fi
    if [ -d "$install_dir/code" ]; then
        chown -R "root:$app" "$install_dir/code"
    fi
    if [ -d "$install_dir/code/public/assets" ]; then
        chmod o+x "$install_dir/code" "$install_dir/code/public"
        chmod -R o=rX "$install_dir/code/public/assets"
    fi
}

# Für Installation und Aktualisierung.
webseite_einrichten() {
    datenbank=$data_dir/$app.sqlite "$php" "$YNH_APP_BASEDIR/conf/konfig.php" setzen datenbank
    ynh_config_add_phpfpm
    ynh_config_add --template="cron" --destination="/etc/cron.d/$app"
    # Die App braucht nur den Benutzernamen. Ohne diese Einstellung reicht YunoHost auch das Passwort weiter.
    # Sie muss gelten, bevor nginx die Seite öffnet.
    ynh_app_setting_set --key=auth_header --value=basic-without-password
    yunohost app ssowatconf
    ynh_config_add_nginx
}
