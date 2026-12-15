# Changelog

Alla anmärkningsvärda ändringar dokumenteras i den här filen.
Formatet följer [Keep a Changelog](https://keepachangelog.com/sv/1.1.0/) och versionerna följer [SemVer](https://semver.org/lang/sv/).

## [Unreleased]

## [1.2.1-beta1] - 2026-12-15

### Åtgärdat

- Fix: mellanrum dök upp mellan flikarna när huvudfönstret ändrade storlek. Flikknapparna klassades tidigare som "högerkantsknappar" och flöt isär vid resize (kolumnerna till vänster stod kvar medan flikarna från och med "Icinga" följde fönstrets högerkant). Flikarna håller nu alltid ihop som en rad oavsett fönstrets storlek.

## [1.2.0] - 2026-12-04

### Ändrat

- Bannern "Uppdatering tillgänglig" har en egen kryssknapp (⨯) bredvid sig som döljer den till nästa dag; högerklicksdöljet är borttaget. Krysset har samma gula färg som bannern.
- Högerklick på "Uppdatering tillgänglig" döljer nu bannern till nästa dag (tidigare bara för sessionen); dold-status sparas i `Snippets\update_dismissed.txt` (datum + version).

### Borttaget

- Diagnostikaviseringen (TrayTip) från uppdateringskollen är borttagen; kollen körs nu tyst igen.

### Åtgärdat

- Fix: uppdateringskollen kördes aldrig via timern på vissa system (timer-callbacken registreras nu som closure).
- Fix: krasch i bannerns ritning (`gMainBase.Has("Main")` på ett objekt utan Has-metod) fångades och stoppade diagnosloggning.
- Fix: krasch vid start ("Gui.Button has no method named Font") när kryssknappens typsnitt sattes.

### Lagt till

- Uppdateringskoll: knapp "Uppdatering tillgänglig" uppe till höger visar gult när en nyare release finns på GitHub (koll vid start och sedan var 6:e timme). Klick öppnar releases-sidan. Vid privat repo kan en token läggas i `Snippets\update_token.txt`.

## [1.1.0] - 2026-12-02

### Lagt till
- **Flikarna ligger nu i `Snippets\tabs.txt` i stället för i scriptet.** Uppdaterar du scriptet eller hämtar det på nytt behålls dina flikar eftersom inställningarna nu ligger i Snippets-mappen och inte skrivs om i .ahk-filen.
  - Filen skapas med standardflikar vid första körningen; format per rad: `Titel|Filnamn` (relativt Snippets-mappen eller fullständig sökväg).
  - Snippet-redigeraren skriver fliklistan till `tabs.txt`.
  - Äldre versioners `tabs.txt.gammal` återanvänds automatiskt om den finns.
  - Anonymiserad standardflik "Delat" (nätverkssökvägen är en generisk platshållare som ändras i `tabs.txt`).
- **Högerklicksmeny på flikar**: *Välj mapp för fliken...* pekar om valfri flik till en egen mapp (lokal eller nätverk) och *Ny delad flik...* skapar en ny flik som pekar på `mapp\Namn.txt` — enkel hantering av flera delade snippets-mappar.

### Ändrat
- Standardflikarna i scriptet (reserv när `Snippets\tabs.txt` saknas) är utbytta mot generiska exempelflikar **Tabb1–Tabb4**; inga riktiga fliknamn eller sökvägar finns längre i koden.
- Skriptfilerna har fått standardiserade namn: huvudfilen heter `AutoGui.ahk` och den tidigare versionen `AutoGui-v0.9.0.ahk`. Release-assets heter `AutoGui-v<version>.zip`/`.ahk`.
- Release-noter innehåller nu alltid releasens avsnitt ur CHANGELOG.md (tas fram automatiskt av arbetsflödet).
- Betataggar skapar nu prerelease-korrekta releases (arbetsflödet misslyckades tidigare när `--latest` kombinerades med `--prerelease`).

### Åtgärdat
- **Krasch (PCRE execution error -10/-11) när snippet med inklistrad text sparades/redigerades**: text med ogiltiga UTF-16-tecken (ensamma surrogater, t.ex. från urklipp) fick PCRE att vägra köra regex mot snippet-texten, vilket i sin tur gav uppföljningsfel ("The control is destroyed", "no property named TabIdx") när fel-dialogerna stängde redigerar-GUI:n. All snippet-text saneras nu (ogiltiga tecken byts mot U+FFFD) innan regex körs, editor-funktionerna är skyddade mot förstörda kontroller och filerna sparas rena.

## [1.1.0-beta3] - 2026-12-02

### Åtgärdat
- **Krasch (PCRE execution error -10/-11) när snippet med inklistrad text sparades/redigerades**: text med ogiltiga UTF-16-tecken (ensamma surrogater, t.ex. från urklipp) fick PCRE att vägra köra regex mot snippet-texten, vilket i sin tur gav uppföljningsfel ("The control is destroyed", "no property named TabIdx") när fel-dialogerna stängde redigerar-GUI:n. All snippet-text saneras nu (ogiltiga tecken byts mot U+FFFD) innan regex körs, editor-funktionerna är skyddade mot förstörda kontroller och filerna sparas rena.

### Ändrat
- Release-noter innehåller nu alltid releasens avsnitt ur CHANGELOG.md (tas fram automatiskt av arbetsflödet).

## [1.1.0-beta1] - 2026-12-01

### Ändrat (BETA)
- **Flikarna ligger nu i `Snippets\tabs.txt` i stället för i scriptet.** Uppdaterar du scriptet eller hämtar det på nytt behålls dina flikar eftersom inställningarna nu ligger i Snippets-mappen och inte skrivs om i .ahk-filen.
  - Filen skapas med standardflikar vid första körningen; format per rad: `Titel|Filnamn` (relativt Snippets-mappen eller fullständig sökväg).
  - Snippet-redigeraren skriver fortfarande fliklistan — nu till `tabs.txt` i stället för in i scriptet.
  - Äldre versioners `tabs.txt.gammal` återanvänds automatiskt om den finns.
  - Anonymiserad standardflik "Delat" (nätverkssökvägen är nu en generisk platshållare som ändras i `tabs.txt`).

### Före release
- Beta: testa att skapa/döpa om/ta bort flikar och spara i redigeraren, kontrollera att `Snippets\tabs.txt` uppdateras och att en omladdning (Ctrl+Alt+R) behåller flikarna.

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
