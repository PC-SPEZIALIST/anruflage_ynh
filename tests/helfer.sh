# Nachbau der wenigen YunoHost-Helfer, die die geprüften Skripte brauchen. Felder wie in config_panel.toml.
ynh_abort_if_errors() { set -o errexit -o nounset -o pipefail; }
ynh_print_info() { echo "$1"; }
ynh_print_warn() { echo "$1"; }
ynh_die() { echo "$1"; exit 1; }
ynh_app_setting_set() { echo "$*" >> "$EINSTELLUNGEN"; }
ynh_script_progression() { :; }
ynh_config_add() { :; }
ynh_config_add_phpfpm() { :; }
ynh_config_add_nginx() { echo "nginx öffnen" >> "$EINSTELLUNGEN"; }
ynh_config_remove_nginx() { :; }
ynh_systemctl() { :; }
ynh_backup() { :; }
ynh_restore() { :; }
ynh_safe_rm() { rm -rf "$1"; }
# Mit ERSATZ steht nach dem Abzug etwas anderes als der Abzug bereit.
ynh_exec_as_app() {
    "$@"
    if [ "$1" = "$php" ] && [ -n "${ERSATZ:-}" ]; then ln -sfn "$ERSATZ" "$data_dir/sicherung.sqlite"; fi
}
ynh_app_config_run() {
    local feld text
    case $1 in
        show)
            for feld in zustand deploy_schluessel messung_stand messung_ausgabe placetel_token docbee_url docbee_token; do
                text=$("get__$feld")
                printf '%s:\n%s\n' "$feld" "${text//$'\n'/$'\n'  }"
            done
            ;;
        apply)
            for feld in placetel_token docbee_url docbee_token; do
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
