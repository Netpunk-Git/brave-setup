# brave-setup

Richtet Brave unter Windows mit einem Befehl so ein, wie ich ihn haben will.

## Installation

PowerShell **als Administrator** öffnen:

```powershell
irm https://raw.githubusercontent.com/Netpunk-Git/brave-setup/main/install.ps1 | iex
```

Auf einem PC, auf dem Brave schon benutzt wurde und alles frisch sein soll (das alte Profil wird gesichert, nicht gelöscht):

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Netpunk-Git/brave-setup/main/install.ps1))) -ResetProfile
```

Das Skript ist idempotent, du kannst es nach jedem Update einfach erneut ausführen.

## Was passiert

| Bereich | Einstellung |
|---|---|
| Installation | Brave über winget (systemweit) |
| Erweiterungen (automatisch) | 1Password, BetterTTV, AdGuard AdBlocker, AdGuard Extra |
| Startseite | Google beim Start, Home-Button zeigt Google |
| Lesezeichenleiste | Immer sichtbar (gilt für ein frisches Profil, sonst Darstellung → Lesezeichenleiste → Immer anzeigen) |
| Neuer Tab | Google, über die eigene Erweiterung `google-newtab` |
| Google im Terminal-Look | Suchfeld mit `>`-Prompt, grünem Monospace-Text und grünem Rahmen; Ergebnis-URLs grün in Monospace (ebenfalls `google-newtab`) |
| Terminal-Akzente überall | Grüner Cursor in Textfeldern, Markierung in Bernstein, Inline-Code als dunkler Chip mit grüner Monospace-Schrift, dunkle schmale Scrollbalken (ebenfalls `google-newtab`, Datei `global.css`) |
| Reddit im Terminal-Look | Subreddit grün, Username Bernstein, Meta-Zeile in Monospace, Titel hellgrau, Links im Text grün (Datei `reddit.css`, für Reddit im Dark Mode) |
| Theme | `Terminal Green` im Firefox-Stil: graue Tableiste, dunkle Symbolleiste, grauweiße Lesezeichen, grüne Adresse, aktiver Tab in Bernstein |
| Abgeschaltet | Rewards, Wallet, VPN, Leo (KI), News, Talk, Telemetrie, eingebauter Passwortspeicher |

## Einmalig von Hand

Reihenfolge einhalten: erst Sync, dann das Theme. Beim Anmelden bzw. Synchronisieren setzt Brave die Darstellung zurück und würde ein vorher geladenes Theme ersetzen.

1. **Sync** unter `brave://settings/braveSync/setup`:
   - Erstes Gerät: *Neue Sync-Kette starten*. Den 24-Wörter-Code in 1Password speichern.
   - Jedes weitere Gerät: *Ich habe einen Sync-Code* und den Code eingeben.
2. `brave://extensions` öffnen, **Entwicklermodus** einschalten.
3. **Entpackte Erweiterung laden** und nacheinander auswählen (der Pfad liegt nach dem Skript in der Zwischenablage):
   - `%LOCALAPPDATA%\BraveSetup\extensions\theme-terminal`
   - `%LOCALAPPDATA%\BraveSetup\extensions\google-newtab`
4. `brave://settings/appearance` → **Abgerundete Ecken in Hauptelementen anzeigen** einschalten.

## Warum nicht alles automatisch?

- **Startseite und neuer Tab:** Chromium beachtet die Richtlinien `HomepageLocation`, `RestoreOnStartupURLs` und `NewTabPageLocation` unter Windows nur auf Geräten in einer Domäne oder mit MDM. Deshalb nutzt das Skript `initial_preferences`, die bei einem frischen Profil greifen, und für den neuen Tab eine kleine eigene Erweiterung. Brave's Option „Neuer Tab zeigt Startseite“ funktioniert nicht zuverlässig.
- **Theme und Neuer Tab:** Selbstgebaute Erweiterungen lassen sich auf privaten PCs nicht per Richtlinie installieren, nur Store-Erweiterungen.
- **Sync:** Brave Sync hat kein Konto, sondern eine Sync-Kette mit einem Code. Die lässt sich nicht per Skript anlegen.

Brave zeigt nach dem Setup „Wird von deiner Organisation verwaltet“ an. Das ist normal, sobald Richtlinien gesetzt sind. Kontrolle unter `brave://policy`.

## Anpassen

- Erweiterungen: Liste `$StoreExtensions` in `install.ps1` (ID aus der Web-Store-URL).
- Richtlinien: Liste `$Policies` in `install.ps1`.
- Farben: `extensions/theme-terminal/manifest.json`.
- Startseite: `config/initial_preferences` und `extensions/google-newtab/newtab.js`.

`install.ps1` bleibt bewusst ohne Umlaute, damit Windows PowerShell 5.1 es korrekt liest.

## Theme verschwunden?

Wählt man in Brave unter Darstellung → Design eine Farbe (oder übernimmt Brave beim Anmelden eine), ersetzt das das Theme. Aus demselben Ordner nimmt Brave es danach nicht mehr an, weil es die Erweiterung wiedererkennt. Lösung: den Ordner unter neuem Namen kopieren und diesen laden.

```powershell
Copy-Item "$env:LOCALAPPDATA\BraveSetup\extensions\theme-terminal" "$env:LOCALAPPDATA\BraveSetup\extensions\theme-terminal-2" -Recurse
```

Dann unter `brave://extensions` → **Entpackte Erweiterung laden** → `theme-terminal-2`. Das Setup-Skript aktualisiert solche Kopien bei jedem Lauf automatisch mit.

## Theme aktualisieren

Themes erscheinen nicht in der Liste unter `brave://extensions`, es gibt dort also keinen Neuladen-Knopf. Nach einer Farbänderung: Setup-Skript ausführen, dann unter `brave://extensions` → **Entpackte Erweiterung laden** denselben Ordner nochmal wählen, aus dem das Theme gerade geladen ist (z.B. `theme-terminal-2`).

## Google-Erweiterung aktualisieren

`google-newtab` erscheint unter `brave://extensions` als „Google New Tab + Terminal“. Nach einer Änderung: Setup-Skript ausführen, dann bei der Erweiterung auf den runden Pfeil (**Neu laden**) klicken und offene Google-Tabs neu laden. Die Farben stehen in `extensions/google-newtab/terminal.css` (Google) , `reddit.css` (Reddit) und `global.css` (alle Seiten).
