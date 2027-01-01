#!/bin/bash

# Deploy Key und lokal.php mit den Zugangsdaten. Liegt außerhalb des Codes und wird mitgesichert.
export geheim=/etc/$app app
php=php8.4
dienst=$app-messen

rechte_setzen() {
    chown "root:$app" "$install_dir" "$geheim"
    chmod 750 "$install_dir" "$geheim"
    chown root:root "$geheim"/deploy_ed25519*
    chmod 600 "$geheim/deploy_ed25519"
    if [ -f "$geheim/lokal.php" ]; then
        chown "root:$app" "$geheim/lokal.php"
        chmod 640 "$geheim/lokal.php"
    fi
    if [ -d "$install_dir/code" ]; then
        chown -R "root:$app" "$install_dir/code"
    fi
}
