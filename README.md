# AHK Snippetverktyg

Ett AutoHotkey v2-script för snippet-hantering: snippets, urklippshistorik, kö, kommando-skapare och snippet-redigerare — i ett enda skript med Windows 11-look (mörkt/ljust tema efter systemet, accentfärg, rundade GDI+-ritade knappar och Segoe Fluent Icons-ikoner).

## Kom igång

1. Installera [AutoHotkey v2.0](https://www.autohotkey.com/).
2. Kör `AutoGui_Newgui delat test.ahk` (dubbelklicka eller via `autohotkey.exe`).
3. Tryck **Ctrl+Alt+Space** för att öppna huvudfönstret. Klicka på **?** där för fullständig hjälp (inbyggd hjälpruta).

Vid första körning skapas mappen `Snippets\` bredvid skriptet med tomma filer för varje flik.

## Viktigaste genvägar

| Genväg | Funktion |
|---|---|
| `Ctrl+Alt+Space` | Öppna huvudfönstret |
| `Ctrl+Alt+Shift+Space` | Centera huvudfönstret |
| `Ctrl+Alt+V / T / A` | Kör senaste egna urklipp (normal / raw / ascii) |
| `Ctrl+Win+V / T / A` | Kör Windows-urklipp (normal / autotype / ascii) |
| `Ctrl+Alt+G` / `Ctrl+Win+G` | Kör senaste egna respektive Windows-urklipp som raw |
| `Ctrl+Alt+I` | Klistra in de två senaste oklistrade urklippen (inloggningsläge: användarnamn + lösenord + Enter) |
| `Ctrl+Alt+O` | Klistra in senaste oklistrade urklipp + Enter |
| `Ctrl+Alt+J` | Öppna kommando-skaparen |
| `Ctrl+Alt+E` | Öppna snippet-redigeraren |
| `Ctrl+Alt+R` | Ladda om snippets |
| `Ctrl+Alt+Q` | Ladda om skriptet |
| `Shift+Alt+1..9` | Klistra in post 1–9 från urklippshistoriken (raw) |
| `Esc` (under körning) | Avbryt pågående utskick |

## Funktioner

- **Flikar** – snippet-samlingar i separata textfiler (Standard, Win, Lin, Icinga, GUIn, Patch, Signaturer, Diskar, Delat m.fl.). Fliklistan sparas i `Snippets\tabs.txt` (radformat: `Titel|Fil`), så den överlever uppdateringar och ny nedladdning av scriptet. Filen skapas med standardflikar vid första körningen och ändras enklast i snippet-redigeraren.
- **Snippets i markdown-liknande format** – `##` skapar grupper, `###` under-snippets i filerna under `Snippets\`.
- **Urklippshistorik** – sparar text, bilder och fillistor i `Snippets\clipboard_history\` (behålls 1 dygn enligt standard), pin-ningsbara, med filter: Alla / Text / Bilder / Filer / Annat + filändelser.
- **Kö** – lägg upp flera snippets i ordning och skicka dem i sekvens; kan rensas efter körning.
- **Autotype** – valbart läge (normal, autotype, ascii, raw) med justerbart teckenfördröjning (`AutotypeCharDelay`), valfri extra fördröjning vid vanlig körning, avbrott med `Esc`.
- **Variabler i snippets** – `{{@datum}}`, `{{@användare}}` m.fl. (se dialogen Globala variabler) plus variabelminne som kommer ihåg de 5 senaste värdena per textfält. Variabelguiden hjälper till att bygga syntaxen.
- **Kommando-skapare** (`Ctrl+Alt+J`) – bygga kommandon/snippets med mallar.
- **Snippet-redigerare** (`Ctrl+Alt+E`) – redigera alla flikars filer strukturerat: lista, grupper, variabler per snippet, sök, spara med säkerhetskopia i `Snippets\backup\`.
- **Flikhantering** – skapa/döpa om/radera flikar, även på nätverksvägar (t.ex. `S:\` för delade snippets).
- **Delade snippets** – fliken "Delat" kan peka på en nätverksväg (ställs in i `Snippets\tabs.txt` eller i snippet-redigeraren).
- **Fönsterposition** – huvudfönstret, redigeraren och dialoger kommer ihåg sin position (sparas i `Snippets\window.ini`). `Ctrl+Alt+Shift+Space` hämtar hem fönstren till skärmen där musen är.
- **Scriptet sparar inställningar i sig självt** – flikar (AUTO-TABS) och senaste inställningar (AUTO-SETTINGS) skrivs som block högst upp i .ahk-filen.

## Fil- och mappstruktur

```
AutoGui_Newgui delat test.ahk   <- hela verktyget (skriptet)
Snippets\                       <- skapas vid första körning
  Snippets.txt                  <- flik: Standard
  W Kommandon.txt               <- flik: Win
  L Kommandon.txt               <- flik: Lin
  Icinga.txt, GUI.txt, Patch.txt, Signaturer.txt, Diskar.txt
  tabs.txt                      <- fliklistan (Titel|Fil) - skapas av scriptet, överlever uppdateringar
  globals.txt                   <- globala variabler
  variable_memory.txt           <- variabelminne
  window.ini                    <- sparade fönsterpositioner
  clipboard_history\            <- urklippshistorik (1 dygns retention)
  backup\                       <- säkerhetskopior från snippet-redigeraren
```

## Konfiguration

De flesta inställningar ligger i konfigurationsblocket högst upp i skriptet:

- `SnipDir` – var snippets och data sparas (standard: `A_ScriptDir\Snippets`)
- `ClipboardRetentionDays` – hur länge urklippshistorik behålls (standard 1 dag)
- `SaveSentSnippetsToHistory` – spara skickade snippets i historiken
- `AutotypeCharDelay` – fördröjning i ms per tecken vid autotype (standard 40)
- `ScriptEditor` – vilken editor som öppnas vid "redigera fil" (standard `notepad.exe`)
- `SnipTabs` – flikarnas titlar och filvägar; lagras i `Snippets\tabs.txt`, inte i scriptet
- `DefaultTabs` – standardflikar som används när `Snippets\tabs.txt` saknas

## Extensiering / anteckningar

- Utforskningsläge: klistra in `{Tab}` och `{Enter}` direkt i snippets — se avsnittet "Tangenter i snippets" i hjälpen.
- RDPCLIP-stöd finns inbyggt (fix för urklipp i Remote Desktop-sessioner).
- `^Esc`-avbrottet deklareras globalt så att avbrott under utskick fungerar.

## Releases och changelog

- [Releases](https://github.com/mmelin6477/ahk-snippetverktyg/releases) innehåller ett zip-paket per version (skript + README + changelog).
- [CHANGELOG.md](CHANGELOG.md) dokumenterar ändringar per version (Keep a Changelog-format).

Så här släpper du en ny version:

```powershell
# 1. Uppdatera CHANGELOG.md med ändringarna
# 2. Tagga och pusha:
git tag v1.0.1
git push origin v1.0.1
```

Workflowen `.github/workflows/release.yml` paketerar skriptet och skapar sedan en release med automatiskt genererade ändringsnoter (från commits sedan förra taggen). Den kan också köras manuellt via **Actions → Release → Run workflow** (då skapas inget paket för ny tagg utan fungerar som test).

## Licens

Privat projekt — ingen öppen licens satt.
