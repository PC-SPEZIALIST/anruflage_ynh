#!/bin/bash
# Holt die neueste fertige Version der Anruflage: den höchsten Tag wie v1.2.3, der auf main liegt.
# Als root läuft hier nur Git. Code aus dem Repo führt immer der App-Benutzer aus.
# Aufruf: version-holen.sh APP INSTALLATIONSORDNER GEHEIMORDNER PHP [QUELLE]
set -euo pipefail
umask 027
export LC_ALL=C.UTF-8
app=$1 basis=$2 geheim=$3 php=$4 quelle=${5:-git@github.com:PC-SPEZIALIST/Anruflage.git}
hier=$(cd "$(dirname "$0")" && pwd)
neu=$basis/code.neu
fehler() { echo "$*" >&2; exit 1; }

# Nur der eigene Schlüssel und nur der fest hinterlegte Server von GitHub.
export GIT_SSH_COMMAND="ssh -F /dev/null -i '$geheim/deploy_ed25519' -o IdentitiesOnly=yes -o BatchMode=yes -o ConnectTimeout=20 -o StrictHostKeyChecking=yes -o UserKnownHostsFile='$hier/github_known_hosts' -o GlobalKnownHostsFile=/dev/null"
export GIT_TERMINAL_PROMPT=0

rm -rf "$neu"
trap 'rm -rf "$neu"' EXIT
ausgabe=$(timeout 300 git clone --quiet --no-checkout "$quelle" "$neu" 2>&1) \
    || fehler "$(tail -n 5 <<< "$ausgabe")"$'\n'"GitHub gibt den Code nicht heraus. Ist der Deploy Key eingetragen?"
version=$(git -C "$neu" tag --list 'v*' --merged origin/main --sort=-version:refname | sed -nE '/^v[0-9]+\.[0-9]+\.[0-9]+$/p' | sed -n '1p')
[ -n "$version" ] || fehler "Auf main gibt es noch keine Version. Bitte in GitHub zuerst ein Release wie v0.1.0 anlegen."
git -C "$neu" checkout --quiet --detach "$version"
# Root vergibt gleich und später Rechte im Code, die dürfen nur für Dateien aus dem Repo gelten.
links=$(find "$neu" -type l)
[ -z "$links" ] || fehler "$version enthält symbolische Links und wird nicht eingespielt. Der bisherige Stand bleibt."
chown -R "root:$app" "$neu"
chmod -R u=rwX,g=rX,o= "$neu"

# Die Tests müssen mit dem PHP dieses Servers bestehen, bevor die Version den laufenden Stand ersetzt.
ausgabe=$(runuser -u "$app" -- "$php" "$neu/tests/run.php" 2>&1) \
    || fehler "$(tail -n 20 <<< "$ausgabe")"$'\n'"$version wird nicht eingespielt, die Tests schlagen fehl. Der bisherige Stand bleibt."
rm -rf "$basis/code"
mv "$neu" "$basis/code"
echo "$version ist eingespielt."
