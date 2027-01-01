# Nachbau der wenigen YunoHost-Helfer, die scripts/config braucht. Felder wie in config_panel.toml.
ynh_abort_if_errors() { set -o errexit -o nounset -o pipefail; }
ynh_print_info() { echo "$1"; }
ynh_print_warn() { echo "$1"; }
ynh_die() { echo "$1"; exit 1; }
ynh_app_setting_set() { echo "$*" >> "$EINSTELLUNGEN"; }
ynh_permission_url() { echo "berechtigung $*" >> "$EINSTELLUNGEN"; }
ynh_config_add_nginx() { echo "öffnen $domain$path" >> "$EINSTELLUNGEN"; }
ynh_config_remove_nginx() { echo "schließen $domain" >> "$EINSTELLUNGEN"; }
ynh_app_config_run() {
    local feld text
    case $1 in
        show)
            for feld in zustand deploy_schluessel messung_stand messung_ausgabe placetel_token docbee_url docbee_token adresse; do
                text=$("get__$feld")
                printf '%s:\n%s\n' "$feld" "${text//$'\n'/$'\n'  }"
            done
            ;;
        apply)
            for feld in placetel_token docbee_url docbee_token adresse; do
                [ -n "${!feld+x}" ] || continue
                # Wie bei YunoHost steht der Wert in der Mitschrift von bash -x, wenn sie nicht ins Leere geht.
                [ "${!feld}" != alt ]
                text=$("validate__$feld")
                [ -z "$text" ] || { echo "UNGUELTIG $feld: $text"; exit 0; }
                "set__$feld"
            done
            ;;
        *) "run__$1" ;;
    esac
}
