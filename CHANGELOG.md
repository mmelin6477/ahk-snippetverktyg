# Changelog

Alla anmärkningsvärda ändringar dokumenteras i den här filen.
Formatet följer [Keep a Changelog](https://keepachangelog.com/sv/1.1.0/) och versionerna följer [SemVer](https://semver.org/lang/sv/).

## [1.0.0] - 2026-12-01

### Lagt till
- Första versionen av Snippetverktyget i detta repo
- Flikar med snippets (## skapar grupper, ### under-snippets) i separata textfiler under `Snippets\`
- Urklippshistorik med filter (Alla / Text / Bilder / Filer / Annat + filändelser), pinnbara poster och 1 dygns retention
- Kö-funktioner: lägg upp flera snippets i ordning, kör i sekvens, valbart rensa efter körning
- Autotype-lägen: normal, raw, ascii, autotype — justerbar teckenfördröjning, avbrott med Esc
- Globala variabler i snippets ({{@datum}}, {{@användare}} m.fl.) och variabelminne (5 senaste värden per textfält)
- Kommando-skapare (Ctrl+Alt+J)
- Snippet-redigerare (Ctrl+Alt+E): gruppstruktur, variabellista per snippet, sök, spara med backup i `Snippets\backup\`
- Flikhantering: skapa/döpa om/radera flikar, stöd för nätverksvägar (delade snippets)
- Windows 11-tema: mörkt/ljust efter systemet, accentfärg, rundade GDI+-knappar, Segoe Fluent Icons
- Fönsterpositioner sparas i `Snippets\window.ini`; Ctrl+Alt+Shift+Space hämtar hem fönstren
- RDPCLIP-stöd (fix för urklipp i Remote Desktop-sessioner)
- Scriptet sparar flikar och inställningar i sig självt (AUTO-TABS / AUTO-SETTINGS)
- GitHub Actions-workflow: release med zip-paket och genererade ändringsnoter vid tag-push (v*)
