<?php
declare(strict_types=1);

// Verwaltet die Zugangsdaten in lokal.php für die YunoHost-Oberfläche. Läuft nur als root.
//   anzeigen FELD   YAML für das Eingabefeld. Gespeicherte Schlüssel gehen nie zurück an den Browser.
//   pruefen FELD    gibt einen Fehlertext aus, wenn der Wert in der Umgebungsvariable FELD nicht passt
//   setzen FELD     übernimmt den Wert aus der Umgebungsvariable FELD
//   setzen datenbank   trägt den Ort der Datenbank ein, alles andere bleibt
//   text ART        macht aus stdin ein YAML-Feld: ausgabe, feld, auswahl (erste Zeile ist der Wert) oder eine Hinweisfarbe
// Ort und Gruppe der Datei kommen aus den Umgebungsvariablen geheim und app.

// Feld => [Dienst, Name in lokal.php, geheim]
const FELDER = [
    'placetel_token' => ['placetel', 'token', true],
    'docbee_url' => ['docbee', 'url', false],
    'docbee_token' => ['docbee', 'token', true],
];

$fehler = static function (string $text): never {
    fwrite(STDERR, "$text\n");
    exit(1);
};
$yaml = static function (array $felder): void {
    foreach ($felder as $name => $wert) {
        echo "$name: ", json_encode($wert, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR), "\n";
    }
};

[$befehl, $feld] = array_slice($argv, 1) + ['', ''];
if ($befehl === 'text') {
    $text = rtrim(mb_scrub((string) stream_get_contents(STDIN), 'UTF-8'));
    // In der Oberfläche darf aus der Ausgabe weder HTML noch Markdown werden.
    $sicher = (string) preg_replace(['/[<>&`]/', '/[^\P{C}\n]/u'], '', $text);
    $yaml(match ($feld) {
        'ausgabe' => ['ask' => $sicher === '' ? '' : "```\n$sicher\n```"],
        'feld' => ['value' => $text],
        'auswahl' => ['value' => strtok($text, "\n"), 'choices' => array_slice(explode("\n", $text), 1)],
        'success', 'info', 'warning', 'danger' => ['ask' => $sicher, 'style' => $feld],
        default => $fehler("Unbekannte Art: $feld"),
    });
    exit(0);
}

$datei = getenv('geheim') . '/lokal.php';
$lokal = is_file($datei) ? require $datei : ['zugang' => []];
$speichern = static function (array $lokal) use ($datei, $fehler): never {
    $inhalt = "<?php\n// Geschrieben von der YunoHost-App. Bitte nur in der YunoHost-Verwaltung ändern.\nreturn " . var_export($lokal, true) . ";\n";
    // Erst daneben schreiben, dann umbenennen: Die App sieht nie eine halbe Datei.
    umask(0077);
    $neu = "$datei.neu";
    file_put_contents($neu, $inhalt) === strlen($inhalt) && chgrp($neu, (string) getenv('app')) && chmod($neu, 0640) && rename($neu, $datei)
        || $fehler('Die Einstellungen lassen sich nicht speichern.');
    exit(0);
};
if ($befehl === 'setzen' && $feld === 'datenbank') {
    $speichern(['datenbank' => getenv('datenbank') ?: $fehler('Der Ort der Datenbank fehlt.')] + $lokal);
}

isset(FELDER[$feld]) || $fehler("Unbekanntes Feld: $feld");
[$dienst, $name, $geheim] = FELDER[$feld];
$alt = $lokal['zugang'][$dienst][$name] ?? '';
if ($befehl === 'anzeigen') {
    $yaml($geheim
        ? ['value' => '', 'help' => $alt === '' ? 'Noch nicht eingetragen.' : 'Gespeichert. Leer lassen, um den Schlüssel zu behalten.']
        : ['value' => $alt]);
    exit(0);
}

$wert = trim((string) getenv($feld));
// YunoHost übergibt leere Felder je nach Weg als leeren Text oder als „None“.
$wert = $wert === 'None' ? '' : $wert;
if ($geheim) {
    $mangel = preg_match('/^[\x21-\x7e]*$/D', $wert) ? '' : 'Der Schlüssel enthält Leerzeichen, Umlaute oder Zeilenumbrüche. Bitte neu kopieren.';
} else {
    $wert = rtrim($wert, '/');
    $mangel = preg_match('#^(https://[a-z0-9.-]+(:\d{1,5})?)?$#Di', $wert) ? '' : 'Nur die Adresse des Servers mit https, ohne Pfad. Beispiel: https://firma.docbee.com';
}
if ($befehl === 'pruefen') {
    echo $mangel;
    exit(0);
}
$befehl === 'setzen' || $fehler('Unbekannter Aufruf.');
$mangel === '' || $fehler("$feld: $mangel");
if ($geheim && $wert === '') {
    exit(0);
}
$lokal['zugang'][$dienst][$name] = $wert;
$speichern($lokal);
