# AHK Snippetverktyg

Ett AutoHotkey v2-script för snippet-hantering: snippets, urklippshistorik, kö, kommando-skapare och snippet-redigerare — i ett enda skript med Windows 11-look (mörkt/ljust tema efter systemet, accentfärg, rundade GDI+-ritade knappar och Segoe Fluent Icons-ikoner).

---

## Innehåll

1. [Kom igång](#kom-igång)
2. [Huvudfönstret](#huvudfönstret)
3. [Källor: Urklipp, Snippet, Historik, Kö](#källor)
4. [Skicklägen](#skicklägen)
5. [Flikar och snippet-filformat](#flikar-och-snippet-filformat)
6. [Flikmenyn (högerklick)](#flikmenyn)
7. [Variabler](#variabler)
8. [Urklippshistoriken](#urklippshistoriken)
9. [Kön](#kön)
10. [Text och bilder i samma meddelande](#text-och-bilder-i-samma-meddelande)
11. [Kommando-skaparen](#kommando-skaparen)
12. [Snippet-redigeraren](#snippet-redigeraren)
13. [Målfönster och skickning](#målfönster-och-skickning)
14. [RDPCLIP](#rdpclip)
15. [Utseende och tema](#utseende-och-tema)
16. [Alla snabbkommandon](#alla-snabbkommandon)
17. [Hur allt fungerar under huven (teknisk genomgång)](#hur-allt-fungerar-under-huven)
18. [Fil- och mappstruktur](#fil--och-mappstruktur)
19. [Konfiguration](#konfiguration)
20. [Dataformat på disk](#dataformat-på-disk)
21. [Vanliga frågor och problemlösning](#vanliga-frågor-och-problemlösning)
22. [Releases och changelog](#releases-och-changelog)

---

## Kom igång

1. Installera [AutoHotkey v2.0](https://www.autohotkey.com/).
2. Kör `AutoGui.ahk` (dubbelklicka eller via `autohotkey.exe`).
3. Tryck **Ctrl+Alt+Space** för att öppna huvudfönstret. Klicka på **?** där för inbyggd hjälp.

Vid första körningen skapas mappen `Snippets\` bredvid skriptet med flikfilerna som listas i `Snippets\tabs.txt`. Scriptet ligger i systemfältet (tray) när fönstret är stängt och fortsätter övervaka urklipp.

**Så startar scriptet (exakt ordning):**

1. Läser konfigurationen överst i filen (`SnipDir`, fördröjningar osv.).
2. `LoadTabsConfig()` — läser `Snippets\tabs.txt`. Saknas filen skrivs `DefaultTabs` (Tabb1–Tabb4 + Delat) dit som engångsmall.
3. `EnsureStorage()` — skapar mappar och saknade flikfiler, även på nätverksvägar.
4. `LoadAllSnips()` — parsa alla flikfiler till minnet.
5. `LoadClipboardHistory()` — läser in historiken från `Snippets\clipboard_history\`.
6. Huvudfönstret förbyggs osynligt (`PrebuildMainGui`) så att första öppnandet går snabbt.

---

## Huvudfönstret

Öppnas med `Ctrl+Alt+Space`. Fönstret är uppdelat så här:

| Del | Vad som finns |
|---|---|
| Flikrad (överst) | En knapp per flik. Aktiv flik är accentfärgad. `Ctrl+Tab`/`Ctrl+Shift+Tab` bläddrar. Högerklick öppnar flikmenyn. |
| Sökruta | Filterar snippets, urklippshistorik och kö **samtidigt** medan du skriver. Första träffen markeras direkt, så sökord + Enter räcker. Krysset rensar. |
| Lista (mitten) | Visar innehållet i aktiv källa (snippetlista, historiklista eller kölista). |
| Preview (höger) | Förhandsvisning av markerad post: text i en ruta, bilder som bild, filer som full sökvägslista. |
| Köpanel | Listan över köposter med knappar Kopiera / Ta bort / Flytta upp / Flytta ner / Töm kö. |
| Knapprad | `Klistra in` / `Skriv` / `ASCII` / `Råtext` (primär åtgärd heter olika per källa), `Använd urklipp`, `Behåll öppet`, skrivfördröjning, `Klick före inklistring`, `Login`, `?`. |
| Statusrad (nederst) | Visar aktiv källa och vad primärknappen gör. Nere till höger: rdpclip-status med start/stopp/omstart-knappar. |

**Uppdateringskollen:** scriptet kollar GitHub efter nyare releaser (vid start och sedan var 6:e timme). Finns en nyare version än den som är inbyggd i scriptet visas en gul knapp **"Uppdatering tillgänglig"** uppe till höger. Klick öppnar releases-sidan; högerklick döljer knappen till nästa start. Kollen går tyst — visas inget finns det ingen ny version (eller ingen kontakt).

**Beteende du märker direkt:**

- **Sökfiltrering är live** — varje tecken kör `PerformLiveSearch()` och matchar mot titel, text och (i historiken) filändelser.
- **Pil upp/ner** i sökrutan flyttar markeringen i den aktiva listan; **Enter** kör primäråtgärden, **Ctrl+Enter** = Skriv, **Shift+Enter** = lägg i/ta ur kö, **Ctrl+L** = login.
- **Dubbelklick** på en textsnippet kör Råtext direkt. Dubbelklick på historikpost kör den (text) eller återställer och klistrar in den (bild/filer/binary).
- **Ctrl+klick** på en rad lägger till/ta bort den i kön.
- **Behåll öppet**: kryssruta som döljer GUI:t under körning och visar det igen efteråt — så du kan skicka till ett annat fönster utan att fokus byts tillbaka för tidigt.
- Fönstret kan dras i kanterna för att ändra storlek; storleken och positionen sparas per dator i `Snippets\window.ini`.
- `Ctrl+Alt+Shift+Space` öppnar och centrerar fönstret på skärmen där muspekaren är — räddar fönster som hamnat utanför skärmen efter skärmbyte.

---

## Källor

Längst ner väljer du vilken källa listan och previewn visar. Källorna är:

| Källa | Innehåll | Primär åtgärd |
|---|---|---|
| **Urklipp** | Det som ligger i Windows-urklipp just nu | Klistra in |
| **Snippet** | Text från flikfilerna, filtrerad av sökrutan | Infoga |
| **Historikpost** | Poster från scriptets egen urklippshistorik | Klistra in |
| **Kö** | Flera textposter som körs i följd | Kör kö |

Källa växlas genom att klicka i listorna eller knappen **Använd urklipp**. Previewn följer alltid aktiv källa.

---

## Skicklägen

All skickning kan ske i fyra lägen. Skillnaden är *hur* texten färdas till målfönstret:

| Läge | Hur det fungerar | Bra för |
|---|---|---|
| **Klistra in / Infoga** | Sätter urklipp till texten och skickar `Ctrl+V` (eller återställer hela ClipboardAll-posten för historik) | Snabbast, bevarar radbrytningar |
| **Skriv (autotype)** | Skriver tecken för tecken via `SendEvent` + `{Text}` med fördröjning per tecken (`AutotypeCharDelay`, standard 40 ms) | Fält som inte accepterar inklistring |
| **ASCII** | Skickar ASCII-koder där det går | System som feltolkar unicode |
| **Råtext** | Skriver texten tecken för tecken **utan** specialtolkning | Terminaler, RDP, fält som tolkar `!^+#` |

- **Tangenter i snippets:** `{Tab}` och `{Enter}` i en snippet skickas som tangenttryck i *alla* skicklägen. Exempel login: `{{användare}}{Tab}{{lösenord}}{Enter}`. Exempel kommando: `ipconfig /all{Enter}`. Skriv tangenten på samma rad som texten (en radbrytning skickas också). Gäller snippets, kön och kommando-skaparen — inte urklipp och historik.
- **Klick före inklistring:** valfri vänsterklick i målfönstret före vanlig inklistring (fördröjning i ms i rutan bredvid) — för fält som behöver fokus först.
- **Skrivfördröjning:** styr pausen per tecken i lägena Skriv/ASCII/Råtext.
- **Avbrott:** `Ctrl+Esc` sätter abortflaggan så att pågående skickning stoppas.

---

## Flikar och snippet-filformat

**Flikar** är snippet-samlingar i separata textfiler under `Snippets\`. Fliklistan lagras i **`Snippets\tabs.txt`** (radformat: `Titel|Fil`), *inte* i scriptet — därför överlever flikarna uppdateringar och ny nedladdning av scriptet. Rader som börjar med `;` är kommentarer. En filsökväg med enhetsbeteckning eller `\\` (t.ex. `S:\Delade snippets\Delat.txt`) tolkas som absolut sökväg; annars relativt `Snippets\`.

**Filformatet (markdown-liknande):**

```text
## Rubrik
Själva snippet-texten
kan vara flera rader.

## Huvudrubrik
### Undersnippet 1
text...
### Undersnippet 2
text...
```

- `##` skapar en vanlig snippet (eller huvudrubrik).
- `###` direkt under en `##`-rubrik skapar grupperade undersnippets som visas som underpunkter.
- Titeln kan innehålla variabler (se [Variabler](#variabler)).

Filerna går att redigera i valfri texteditor (`Redigera`-knappen eller flikmenyn), men snippet-redigeraren är det enklaste sättet.

---

## Flikmenyn

Högerklicka på en flikknapp för att öppna menyn:

| Menyval | Vad som händer |
|---|---|
| **Redigera snippets** | Öppnar snippet-redigeraren på fliken |
| **Redigera filen som text** | Öppnar flikfilen i `ScriptEditor` (standard Anteckningar) |
| **Öppna snippetmappen** | Öppnar mappen flikfilen ligger i i Utforskaren |
| **Välj mapp för fliken...** | Välj valfri mapp (t.ex. en nätverksväg); fliken pekas om till `mapp\Fliktitel.txt` och filen skapas om den saknas. Konfigurationen sparas direkt i `tabs.txt`. |
| **Ny delad flik...** | Frågar efter fliknamn + mapp och skapar en ny flik som pekar på `mapp\Namn.txt`. Duplicate-namn avvisas. Perfekt för flera delade snippets-mappar. |
| **Ladda om snippets** | Läser om flikfilerna från disk |

**Så fungerar "Delat"/delade flikar:** fliken `Delat` pekar som standard på `Snippets\Delat.txt`. Högerklicka → **Välj mapp för fliken...** och peka den till t.ex. `S:\Delade snippets` — alla i gruppen kan dela samma fil. Vill du ha flera delade mappar skapar du fler flikar med **Ny delad flik...**. Inga sökvägar är inbakade i scriptet; allt styrs av din lokala `tabs.txt`, vilket gör installationen helt anonym/portabel.

---

## Variabler

Variabler fylls i i en dialogruta innan snippeten skickas. Syntaxen:

| Syntax | Resultat |
|---|---|
| `{{namn}}` | Vanligt textfält |
| `{{namn|default=värde}}` | Textfält med förifyllt värde |
| `{{namn|dropdown:A, B, C}}` | Rullista |
| `{{namn|dropdown:A, B|default=B}}` | Rullista med förval |
| `{{namn|radio:A, B, C}}` | Radioknappar |
| `[[val1, val2, val3]]` | Kryssrutegrupp; valen returneras i den ordning du klickar dem |
| `[[REPEAT]] ... [[/REPEAT]]` | Block som kan upprepas flera gånger (rader stödjer även textfält/dropdown/radio) |

**Globala variabler** fylls i automatiskt och frågar aldrig: `{{@namn}}`. Inbyggda finns för datum/tid, t.ex. `{{@datum}}` och `{{@datum:yyyy-MM-dd}}`, plus `{{@ip}}` (lokal IPv4). Egna globala variabler hanteras under **Globala variabler...** i redigeraren och sparas i `Snippets\globals.txt`. Globala värden kan i sin tur referera till andra globala.

**Variabelminnet** kommer ihåg de 5 senaste värdena per variabelnamn och erbjuder dem i rullistan i variabelrutan. Variabler vars namn liknar lösenord/token/nyckel sparas **aldrig**. Minnet ligger i `Snippets\variable_memory.txt` och kan rensas i globala-variabler-dialogen.

**Variabelguiden** (i redigeraren, "Infoga variabel") bygger syntaxen åt dig med dropdown för typ, namn, alternativ och default — ingen kod behövs.

---

## Urklippshistoriken

- **Nya urklipp sparas automatiskt** (scriptet övervakar urklipp i bakgrunden).
- Hela clipboard-posten sparas via `ClipboardAll` — alltså text, bilder, fil-/mapplistor och andra format.
- **Lagring:** en post blir flera filer i `Snippets\clipboard_history\`:
  - `<namn>.clip` — hela ClipboardAll-bloben (används vid återställning)
  - `<namn>.txt` — textdelen (används av sökning, kö, raw-skickning)
  - `<namn>.ini` — metadata (typ, tidpunkt); skrivs **sist** — det är den som gör posten synlig
  - `<namn>.preview.png` — förhandsbild för bildposter
  - `<namn>.ini.pin` — pin-markering
- **Fäst post håller posten kvar överst** (pins sorteras före vanliga, och Flytta upp/ner fungerar på fästa).
- **Filterchips** ovanför listan: `Alla`, `Text`, `Bilder`, `Filer`, `Annat` — plus automatknappar för filändelser som hittats i kopierade filer (.png, .jpg, .pdf ...). De vanligaste visas, resten under **Fler ▾**. Klicka på ett aktivt filter igen för att gå tillbaka till Alla. Filtret kombineras fritt med sökrutan.
- **Retention:** poster rensas efter `ClipboardRetentionDays` (standard 1 dygn) — *om* de inte är fästa.
- Bildposter får previewbild; fil-/mapposter visar kort sammanfattning i listan och full sökvägslista i previewn.
- Icke-text (bild/filer/binary) kan återställas med **Klistra in** men inte köras som Skriv/ASCII/Råtext.

---

## Kön

Kön är en temporär "spellista" av poster som skickas i följd:

- **Lägg i kö** (eller Ctrl+klick på rad): lägger vald snippet, texthistorikpost eller bildhistorikpost i kön.
- **Kör kö** skickar posterna i ordning, en i taget.
- **Kopiera** lägger hela kön (text + bilder) i urklipp som **ett** meddelande.
- **Ta bort ur kö / Töm kö / Flytta upp / Flytta ner** hanterar ordningen.
- **Töm kö efter körning:** kryssruta som rensar kön automatiskt efter körning.
- I **login-läget** används köposterna som användarnamn/lösenordssekvens: post + `Tab` emellan, `Enter` efter sista.
- Kö med bilder kan inte köras som Skriv/ASCII/Råtext eller login — bara Klistra in/Kopiera.

---

## Text och bilder i samma meddelande

- Lägg text och bilder i kön i rätt ordning (Ctrl+klick eller "Lägg i kö").
- **Kopiera** bygger ett *rikt* urklippsmeddelande (`SetRichClipboard`) med flera format samtidigt: vanlig text (`CF_TEXT`), HTML (`CF_HTML`), RTF och bilder.
- **Klistra in** med kön som källa klistrar in allt direkt i målfönstret.
- Program som tar emot formaterad text (Teams, Outlook, Word, webbläsare) får text + bilder ihop; program som bara tar vanlig text får bara texten.

---

## Kommando-skaparen

Öppnas med `Ctrl+Alt+J`. Ett snabbfönster där du skriver eller klistrar in egen text/kommandon och kör direkt:

- Samma variabelsyntax fungerar här (textfält, dropdown, radio, checkboxgrupper, repeat-block).
- Texten kan köras i alla skicklägen.
- Har egen **Behåll öppet**-ruta — lämplig för kommandon du upprepar.
- `Esc`/stäng-rutan stänger; innehållet finns kvar så länge fönstret lever.

---

## Snippet-redigeraren

Öppnas med **Redigera**-knappen eller `Ctrl+Alt+E`. En strukturerad editor för alla flikar:

- **Flikar:** skapa, byt namn på, flytta (upp/ner), ta bort. Nätverksvägar stöds.
- **Snippets:** skapa, klona/duplicera, ta bort, flytta, sortera A–Ö.
- **Grupper:** skapa grupper (`###`) och flytta en snippet till annan grupp via rullistan.
- **Variabler:** infoga med knappar (ingen kod behövs). Listan **Variabler i snippeten** visar vad texten innehåller — dubbelklicka på en rad för att ändra t.ex. alternativen i en rullista.
- **Sök** (`Ctrl+F`) söker på titel och text i **alla** flikar.
- **Testa snippet** visar det ifyllda resultatet utan att skicka något.
- **Spara allt** (`Ctrl+S`) skriver filerna och tar automatiskt säkerhetskopia i `Snippets\backup\`.
- Ogiltiga rader (t.ex. `##` utan titel) fångas av valideringen med tydligt felmeddelande innan något sparas.
- **Globala variabler...** öppnar hanteringen av `{{@namn}}`-variabler (ny/radera/rensa minne).

---

## Målfönster och skickning

- Scriptet försöker minnas och **återaktivera senaste målfönstret** (`CaptureTargetWindow`/`EnsureTargetWindowActive`) — dvs. fönstret som var aktivt innan GUI:t öppnades.
- **Modifieringstangenter** (Ctrl/Shift/Alt/Win) väntas ut innan skickning, så du kan hålla tangenten när du triggar.
- **SV/EN-knapparna** byter tangentbordslayout i målfönstret (laddar layout via `LoadKeyboardLayoutHandle`) — så åäö blir rätt även på engelsk layout.
- Skickningen kan avbrytas med `Ctrl+Esc` mitt i.
- Det som skickas via **Login** sparas inte i historiken.

---

## RDPCLIP

Nere till höger i statusraden visas status för `rdpclip.exe` (clipboköverföringen i Remote Desktop-sessioner):

- Ikonknappar: **Starta**, **Stoppa**, **Starta om** rdpclip.exe.
- Praktiskt när clipboard i RDP beter sig konstigt — scriptet visar om processen körs och kan fixa den utan att öppna Aktivitetshanteraren.

---

## Utseende och tema

- **Mörkt/ljust** följer Windows-systemtemat automatiskt (`GetSystemTheme`).
- **Accentfärgen** hämtas från Windows (`GetWindowsAccentHex`) och blandas till nyanser för knappar/kanter.
- **Knappar** ritas med GDI+ (`WM_DRAWITEM`): rundade hörn, hover-effekt via `WM_MOUSEMOVE`, ikoner ur Segoe Fluent Icons.
- **Listvyer, rullistor och kryssrutor** temanas via Win32-meddelanden (`WM_CTLCOLOR`, dark-mode-uxtheme, header-tema).
- Typsnitt väljs per system: Segoe UI Variable (annars Segoe UI), Cascadia Mono (annars Consolas).
- Alla fönster (huvud, redigerare, hjälp, dialoger) följer samma tema.

---

## Alla snabbkommandon

### Globala (fungerar överallt)

| Genväg | Funktion |
|---|---|
| `Ctrl+Alt+Space` | Öppna huvudfönstret |
| `Ctrl+Alt+Shift+Space` | Öppna + centrera på muspekarens skärm |
| `Ctrl+Alt+R` | Ladda om snippets och historik |
| `Ctrl+Alt+Q` | Ladda om hela scriptet |
| `Ctrl+Alt+J` | Öppna Kommando-skapare |
| `Ctrl+Alt+E` | Öppna snippet-redigeraren |
| `Ctrl+Alt+I` | Login-sekvens: de 2 senaste **ej fästa** textposterna i egen historik (användarnamn + Tab + lösenord + Enter) |
| `Ctrl+Alt+O` | Kör senaste ej fästa textposten och skicka Enter |
| `Ctrl+Alt+V` / `T` / `A` / `G` | Kör senaste posten från **egen** historik (V=normal, T=raw, A=ascii, G=raw) |
| `Ctrl+Win+V` / `T` / `A` / `G` | Kör nuvarande **Windows**-urklipp (V=normal, T=autotype, A=ascii, G=raw) |
| `Shift+Alt+1..9` | Kör historikpost 1–9 som råtext |
| `Ctrl+Esc` | Avbryt pågående skickning |

### I huvudfönstret

| Genväg | Funktion |
|---|---|
| `Pil upp/ner` | Flytta markering i aktiv lista |
| `Enter` | Primär åtgärd (Klistra in / Infoga / Kör kö) |
| `NumpadEnter` | Samma som Enter |
| `Ctrl+Enter` | Skriv |
| `Shift+Enter` | Lägg i / ta ur kö |
| `Ctrl+L` | Login (råtext direkt) |
| `Ctrl+Tab` / `Ctrl+Shift+Tab` | Nästa / föregående flik |
| `Esc` | Stäng fönstret |

### I snippet-redigeraren

| Genväg | Funktion |
|---|---|
| `Ctrl+S` | Spara allt (med backup) |
| `Ctrl+F` | Fokus till sökrutan |

---

## Hur allt fungerar under huven

För den som vill förstå (eller ändra) scriptet — ~10 400 rader, ~456 funktioner, organiserade i dessa familjer:

### Startsekvens och konfiguration
Konstanter och globala deklareras överst (rad 1–160). `SnipDir` pekar alltid på `A_ScriptDir\Snippets`. `LoadTabsConfig()` → `EnsureStorage()` → `LoadAllSnips()` → `LoadClipboardHistory()` körs i tur och ordning, sedan `PrebuildMainGui()` och tray-menyn.

### Flikar och tabbkonfig
`LoadTabsConfig` / `SaveTabsConfig` läser och skriver `Snippets\tabs.txt` (format `Titel|Fil`). `TabFilePathFromConfig` avgör om vägen är absolut (enhet/UNC) eller relativ `SnipDir`. `MakeSafeFileName` sanerar fliknamn till filnamn. `PointTabToFolder` + `ApplyTabsChanged` är motorerna bakom "Välj mapp..." och "Ny delad flik...": de uppdaterar tabbobjektet, sparar config, skapar filen (`EnsureStorage`) och bygger om GUI:t med nya data.

### Snippetparsning
`LoadSnipsFromFile` → `ParseMdHeading` → `FinalizeCurrentSub`/`FinalizeCurrentMain` → `JoinLines` bygger en trädstruktur i minnet: huvudsnippets (`##`) med undersnippets (`###`) som barn. Reload görs av `ReloadAllSnips()` (`Ctrl+Alt+R`).

### Sökning
`SearchEditChanged` triggar `PerformLiveSearch` vid varje tangent. `QueryMatches` gör case-insensitiv matchning; `GetFilteredSnippetResults` filtrerar aktiv flik. Första träffen väljs automatiskt (`SelectFirstSearchHit`).

### Urklippsövervakning
`OnClipboardChange` → `ClipboardChanged` → `ProcessClipboardChange` → `SaveClipboardHistorySnapshot`. En buffer (`gLastClipBuf`) jämförs med `BuffersEqual` för att undvika dubletter. `DetectClipboardType` klassificerar text/image/files/other. Bildposter rasteriseras till preview-PNG via GDI+ (`LoadImageAsPng`).

### Skickning
`SendSnippet(text, mode, ...)` är navet: bygg ev. variabeldialog (`FillSnippetVariables`), spara i historik (`saveToHistory`), och skicka via `PasteText` (klistra in), `SendDirect_Autotype`/`SendDirect_ASCII`/`SendDirect_Raw` (tecken för tecken). `WaitForModifiersReleased` väntar ut tangenter; `EnsureTargetWindowActive` återfokuserar målfönstret. `KeyTokensToChars`/`PasteTextWithKeys` hanterar `{Tab}`/`{Enter}` bit för bit. `abortScript` flaggas av `Ctrl+Esc` och kollas i alla loopar.

### Kön
`AddQueueItem`/`BuildQueueParts`/`RunQueue`/`SendLoginSequence`. Köposter refererar källa (snippet eller historik) via nycklar (`MakeSnippetQueueKey`/`MakeHistoryQueueKey`) så att ordningen är stabil.

### Rich clipboard
`SetRichClipboard(formats)` sätter flera urklippsformat samtidigt (text, `CF_HTML` via `MakeCfHtml`, RTF via `RtfEscapeText`, bild). `PasteRichParts` klistrar in hela meddelandet i målprogrammet.

### Tema och rendering
`GetCachedTheme`/`GetThemeColors` beräknar palett en gång. `InitOwnerDrawButtons` + `WM_DRAWITEM` + `WM_MOUSEMOVE_BTN` ritar och hoverar knappar. `RegisterCtlTheme`/`WM_CTLCOLOR_DARK`/`WM_NOTIFY_DARK_HEADERS` temar kontroller. `InitDarkUxTheme` aktiverar mörka kontroller via uxtheme.

### Inställningar som lever i scriptet
`SaveSettings()` (kör vid avslut/omstart) skriver de senast använda värdena in i scriptfilen själv — mellan markörerna `;>>> AUTO-SETTINGS` och `;<<< AUTO-SETTINGS` — via `UpdateScriptBlock`. Flikarna ligger däremot i `Snippets\tabs.txt` (skrivs av `SaveTabsConfig`) så att de överlever nedladdning av ny scriptversion. Fönsterpositioner hör till datorn och ligger i `Snippets\window.ini` (`SaveGuiPosition`).

### Redigeraren
`ShowSnippetEditor` bygger ett eget GUI (`Ed*`-familjen, ~60 funktioner): parse (`EdParseTabFile`), serialisering (`EdSerializeTab`), validering (`EdValidateTab`/`EdFindBadLine`), backup (`EdBackupFile`) och skrivning (`EdWriteTabFile`) per flik. Dirty-markering per tab (`EdMarkDirty`/`EdAnyDirty`) styr när Spara är aktiv.

---

## Fil- och mappstruktur

```
AutoGui.ahk   <- hela verktyget (skriptet)
Snippets\                       <- skapas vid första körning
  Tabb1.txt ... Tabb4.txt       <- exempelflikar (engångsmall)
  Delat.txt                     <- standardflik för delade snippets
  tabs.txt                      <- fliklistan (Titel|Fil) - överlever uppdateringar
  globals.txt                   <- globala variabler {{@...}}
  variable_memory.txt           <- variabelminne (5 senaste per namn)
  window.ini                    <- sparade fönsterpositioner (per dator)
  clipboard_history\            <- urklippshistorik (*.clip/*.txt/*.ini/*.png)
  backup\                       <- säkerhetskopior från snippet-redigeraren
```

---

## Konfiguration

De flesta inställningar ligger i konfigurationsblocket överst i skriptet:

- `SnipDir` – var snippets och data sparas (standard: `A_ScriptDir\Snippets`)
- `ClipboardRetentionDays` – hur länge urklippshistorik behålls (standard 1 dag)
- `SaveSentSnippetsToHistory` – spara skickade snippets i historiken
- `AutotypeCharDelay` – fördröjning i ms per tecken vid autotype (standard 40)
- `ScriptEditor` – vilken editor som öppnas vid "redigera fil" (standard `notepad.exe`)
- `SnipTabs` – läses från `Snippets\tabs.txt`, inte hårdkodat
- `DefaultTabs` – engångsmall som skrivs till `tabs.txt` när filen saknas

Inställningar du ändrar i GUI:t (skrivfördröjning, behåll öppet, senaste flik m.m.) skrivs av scriptet själv in i blocket `AUTO-SETTINGS` överst i .ahk-filen vid avslut.

---

## Dataformat på disk

**`Snippets\tabs.txt`** — en rad per flik:

```
; kommentar
Titel|Fil
Delat|Delat.txt
Delat2|S:\Delade snippets\Delat2.txt
```

**Flikfiler** — markdown-liknande (`##` snippet, `###` undersnippet under rubrik, se ovan).

**Historikpost** — fyra filer med samma basnamn: `.clip` (ClipboardAll), `.txt` (text), `.ini` (metadata), ev. `.preview.png` och `.ini.pin`.

**`globals.txt`** — `namn=värde` per rad; värden kan referera andra globala.

---

## Vanliga frågor och problemlösning

**Flikarna försvann efter uppdatering?** De ligger i `Snippets\tabs.txt`. Kopiera den mappen (eller bara `tabs.txt`) när du byter scriptversion — då kommer flikarna tillbaka.

**Ändrade i en flikfil men ser inget?** Kör `Ctrl+Alt+R` (ladda om) eller flikmenyn → *Ladda om snippets*.

**Inklistring hamnar fel ställe?** Aktivera *Klick före inklistring* (sätter fokus i målfönstret först) eller använd *Skriv*.

**Åäö blir fel i RDP/terminal?** Använd *Råtext*-läget, eller SV/EN-knappen för att bytta layout i målfönstret.

**Urklipp i RDP fungerar inte?** Starta om rdpclip.exe med knapparna nere till höger.

**Fönstret hamnade utanför skärmen?** `Ctrl+Alt+Shift+Space` centrerar på muspekarens skärm.

**Avbryta en skickning?** `Ctrl+Esc`.

---

## Releases och changelog

- [Releases](https://github.com/mmelin6477/ahk-snippetverktyg/releases) innehåller per version: `AutoGui-v<version>.zip` (skript + README + changelog) och `AutoGui-v<version>.ahk` (skriptet direkt).
- [CHANGELOG.md](CHANGELOG.md) dokumenterar ändringar per version (Keep a Changelog-format).

Så här släpper du en ny version:

```powershell
# 1. Uppdatera CHANGELOG.md med ändringarna
# 2. Tagga och pusha:
git tag v1.0.1
git push origin v1.0.1
```

Workflowen `.github/workflows/release.yml` paketerar skriptet och skapar release: stabil version (t.ex. `v1.2.0`) markeras som *Latest*, betataggar (`*beta*`) som *prerelease*.

## Licens

Privat projekt — ingen öppen licens satt.
