#Requires AutoHotkey v2.0
#SingleInstance Force

;==================================================
; Snippetverktyg
;   Snippets, urklippshistorik, kö, kommando-skapare och snippet-redigerare.
;   Ctrl+Alt+Space öppnar huvudfönstret - klicka på ? där för full hjälp.
;   Design: Windows 11-stil (mörkt/ljust efter systemet, accentfärg, rundade
;   GDI+-ritade knappar, växlar, ikoner ur Segoe Fluent Icons).
;==================================================
SetWinDelay -1
SetControlDelay -1

;==================================================
; Konfiguration
;==================================================
global SnipDir := A_ScriptDir "\Snippets"
global ClipboardHistoryDir := SnipDir "\clipboard_history"
global ClipboardRetentionDays := 1
global SaveSentSnippetsToHistory := true
global AutotypeCharDelay := 40

; Flikarna lagras i Snippets\tabs.txt (radformat: Titel|Fil) så att de
; överlever uppdateringar/ny nedladdning av scriptet. Filen skapas med
; standardflikar vid första körningen och ändras enklast i snippet-redigeraren.
global SnipTabs := []

; Standardflikar som skrivs till Snippets\tabs.txt när filen saknas.
; Endast en engångsmall – ändra flikar i snippet-redigeraren eller via
; högerklick på fliken (Välj mapp.../Ny delad flik...). "Delat" ligger som
; standard i Snippets-mappen tills du väljer en egen mapp för den.
global DefaultTabs := [
    {Title: "Tabb1", File: "Tabb1.txt"},
    {Title: "Tabb2", File: "Tabb2.txt"},
    {Title: "Tabb3", File: "Tabb3.txt"},
    {Title: "Tabb4", File: "Tabb4.txt"},
    {Title: "Delat", File: "Delat.txt"}
]

global ScriptEditor := "notepad.exe"

; Utseende (Windows 11)
global UiFont := FontExists("Segoe UI Variable Text") ? "Segoe UI Variable Text" : "Segoe UI"
global MonoFont := FontExists("Cascadia Mono") ? "Cascadia Mono" : "Consolas"
global IconFont := FontExists("Segoe Fluent Icons") ? "Segoe Fluent Icons" : "Segoe MDL2 Assets"
global MainW := 1340
global MainH := 780
global gHotBtn := 0
global gMainAnchors := []
global gMainBase := 0

;==================================================
; Globala variabler
;==================================================
global gTargetWinHwnd := 0
global abortScript := false
global guiSnip := 0
global gBtnMeta := Map()
global gBtnDrawInit := false
global gCtlColors := Map()
global gBrushCache := Map()
global gRdpStatusCtrl := 0
global gSelectedTab := 1
global gTabButtons := []
global gTheme := 0

global gHeaderThemes := Map()

global gHistoryLv := 0
global gSelectedHistoryRow := 0
global gClipHistory := []
global gVisibleHistory := []
global gIgnoreClipboardChange := false
global gHistoryPinBtn := 0
global gClipPending := false
global gClipBusy := false
global gClipDataType := 0
global gLastClipBuf := 0

; Filter för urklippshistoriken: all | text | image | files | other | ext:<ändelse>
global gHistFilter := "all"
global gHistChips := []
global gHistExtSlots := []
global gHistExtOverflow := []
global gHistMoreBtn := 0
global gHistChipHwnds := Map()
global gCopyQueueBtn := 0

global gSearchText := ""
global gSearchEdit := 0

global gSnipLv := 0
global gVisibleSnippets := []
global gSelectedSnippetRow := 0
global gSnippetHeaderCtrl := 0

global gPreviewEdit := 0
global gPreviewPic := 0
global gPreviewSource := ""
global gPreviewMode := "text"
global gPreviewBox := 0
global gUseStoredTarget := false
global gIgnoreClipboardUntil := 0

global gKeepGuiOpen := false
global gKeepGuiOpenChk := 0
global gActiveSource := "clipboard"      ; clipboard | snippet | history | queue
global gActiveSourceCtrl := 0
global gCommonQueueToggleBtn := 0
global gAutotypeDelayEdit := 0
global gNormalDelayClick := false
global gNormalDelayClickMs := 300
global gNormalDelayClickChk := 0
global gNormalDelayClickEdit := 0

global gRunNormalBtn := 0
global gRunAutotypeBtn := 0
global gRunAsciiBtn := 0
global gRunRawBtn := 0
global gMoveUpBtn := 0
global gMoveDownBtn := 0
global gClearQueueBtn := 0

global gLastRunSource := ""
global gLastRunTabIdx := 0
global gLastRunItemIdx := 0
global gLastRunHistoryFile := ""

global gSendQueue := []
global gQueueLv := 0
global gSelectedQueueRow := 0
global gQueueHeaderCtrl := 0
global gQueueClearAfterRun := true
global gQueueClearAfterRunChk := 0
global gLoginMode := false
global gLoginModeChk := 0
global gLoginMenu := 0

global guiHelp := 0
global gHelpEdit := 0

global guiCmdCreator := 0
global gCmdCreatorEdit := 0
global gCmdCreatorKeepOpen := false
global gCmdCreatorKeepOpenChk := 0

global gTabContextMenu := 0
global gContextTabIdx := 0

; Flikar, globala variabler och variabelminne (lagras i Snippets-mappen)
global TabsConfigFile := SnipDir "\tabs.txt"
global GlobalsFile := SnipDir "\globals.txt"
global VarMemoryFile := SnipDir "\variable_memory.txt"
global VarMemoryMax := 5
global gVarMem := Map()
global gUserGlobals := Map()
global gSuppressVarMemory := false
global gEd := 0

; Uppdateringskoll mot GitHub-releaser. AppVersion maste matcha
; release-taggens versionnummer (utan "v") - hoj den vid varje release.
global AppVersion := "1.2.1-beta1"
global UpdateCheckRepo := "mmelin6477/ahk-snippetverktyg"
global gUpdateBannerBtn := 0
global gUpdateDismissBtn := 0
global gUpdateDismissed := false
global gUpdateLatestVer := ""

; Senast använda inställningar - skrivs om av scriptet när det avslutas eller laddas om.
;>>> AUTO-SETTINGS
AutotypeCharDelay := 40
gKeepGuiOpen := false
gNormalDelayClick := false
gNormalDelayClickMs := 300
gQueueClearAfterRun := false
gSelectedTab := 1
;<<< AUTO-SETTINGS

LoadTabsConfig()
EnsureStorage()
LoadAllSnips()
LoadClipboardHistory()
LoadUserGlobals()
LoadVariableMemory()
OnExit(OnScriptExit)
OnClipboardChange(ClipboardChanged)
InitDarkUxTheme()
OnMessage(0x007B, WM_CONTEXTMENU_TABS)
SetTimer(PrebuildMainGui, -400)

; Uppdateringskoll: en gang strax efter start, sedan var 6:e timme.
; Tyst om det inte gar (privat repo, inget natverk, rate limit).
SetTimer((*) => CheckForUpdate(), -6000)
SetTimer(CheckForUpdate, 21600000)

;==================================================
; Hotkeys
;==================================================
^!Space::ShowSnippetMenu()
^!+Space::CenterMainGui()
^!R::ReloadAllSnips()
^!Q::Reload()
^!I::UseLatestTwoUnpinnedClipboardItemsLoginHotkey()
^!O::UseLatestUnpinnedClipboardItemEnterHotkey()

^!V::UseLatestOwnClipboardHotkey("normal")
^!T::UseLatestOwnClipboardHotkey("raw")
^!A::UseLatestOwnClipboardHotkey("ascii")

^#V::UseWindowsClipboardHotkey("normal")
^#T::UseWindowsClipboardHotkey("autotype")
^#A::UseWindowsClipboardHotkey("ascii")
^!G::UseLatestOwnClipboardHotkey("raw")
^#G::UseWindowsClipboardHotkey("raw")

^!J::OpenCommandCreatorHotkey()
^!E::ShowSnippetEditor()

+!1::UseClipboardHistoryByIndexHotkey(1, "raw")
+!2::UseClipboardHistoryByIndexHotkey(2, "raw")
+!3::UseClipboardHistoryByIndexHotkey(3, "raw")
+!4::UseClipboardHistoryByIndexHotkey(4, "raw")
+!5::UseClipboardHistoryByIndexHotkey(5, "raw")
+!6::UseClipboardHistoryByIndexHotkey(6, "raw")
+!7::UseClipboardHistoryByIndexHotkey(7, "raw")
+!8::UseClipboardHistoryByIndexHotkey(8, "raw")
+!9::UseClipboardHistoryByIndexHotkey(9, "raw")

; Måste deklareras global - annars sätts bara en lokal variabel och avbrottet fungerar inte
^Esc:: {
    global abortScript := true
}

;==================================================
; Lagring / mappar
;==================================================
EnsureStorage() {
    global SnipDir, ClipboardHistoryDir, SnipTabs

    if !InStr(FileExist(SnipDir), "D")
        DirCreate(SnipDir)

    if !InStr(FileExist(ClipboardHistoryDir), "D")
        DirCreate(ClipboardHistoryDir)

    ; try: en flik kan ligga på en nätverksdisk (t.ex. S:) som inte är ansluten just nu
    for _, tab in SnipTabs {
        if !FileExist(tab.File) {
            try {
                EnsureParentDir(tab.File)
                FileAppend("", tab.File, "UTF-8")
            }
        }
    }
}

;==================================================
; Meddelanderuta
;==================================================
; Huvudfönstret är AlwaysOnTop, så en vanlig MsgBox kan hamna bakom det och se ut som
; att scriptet hängt sig. 262144 = alltid överst.
ShowMsg(text, title := "Snippetverktyg", opts := "") {
    return MsgBox(text, title, Trim(opts " 262144"))
}

EnsureParentDir(filePath) {
    pos := InStr(filePath, "\",, -1)
    if !pos
        return

    dir := SubStr(filePath, 1, pos - 1)
    if (dir != "" && !InStr(FileExist(dir), "D"))
        DirCreate(dir)
}

;==================================================
; Snippets - laddning
;==================================================
ReloadAllSnips() {
    global guiSnip
    LoadAllSnips()
    LoadClipboardHistory()

    if IsObject(guiSnip) {
        RefreshSnippetList()
        RefreshHistoryList()
        RefreshQueueList()
    }
}

LoadAllSnips() {
    global SnipTabs
    for i, tab in SnipTabs
        SnipTabs[i].Items := LoadSnipsFromFile(tab.File)
}

; Regex-fri rubrikparsning (## / ###). Returnerar 3, 2 eller 0.
ParseMdHeading(line, &title) {
    title := ""
    s := LTrim(line, " `t")
    if (SubStr(s, 1, 3) = "###")
        rest := SubStr(s, 4), lvl := 3
    else if (SubStr(s, 1, 2) = "##")
        rest := SubStr(s, 3), lvl := 2
    else
        return 0
    title := Trim(rest, " `t")
    return (title = "") ? 0 : lvl
}

LoadSnipsFromFile(filePath) {
    items := []

    if !FileExist(filePath)
        return items

    try text := FileRead(filePath, "UTF-8")
    catch
        return items

    state := {
        MainTitle: "",
        MainBody: [],
        SubItems: [],
        SubTitle: "",
        SubBody: []
    }

    for rawLine in StrSplit(text, "`n", "`r") {
        line := RTrim(rawLine, "`r`n")

        lvl := ParseMdHeading(line, &hTitle)
        if (lvl = 3) {
            if (state.MainTitle != "") {
                FinalizeCurrentSub(state)
                state.SubTitle := hTitle
                state.SubBody := []
            }
        }
        else if (lvl = 2) {
            FinalizeCurrentMain(state, items)
            state.MainTitle := hTitle
            state.MainBody := []
            state.SubItems := []
            state.SubTitle := ""
            state.SubBody := []
        }
        else {
            if (state.SubTitle != "")
                state.SubBody.Push(rawLine)
            else if (state.MainTitle != "")
                state.MainBody.Push(rawLine)
        }
    }

    FinalizeCurrentMain(state, items)
    return items
}

FinalizeCurrentSub(state) {
    if (state.SubTitle = "")
        return

    body := JoinLines(state.SubBody)
    body := Trim(body, "`r`n")

    state.SubItems.Push({
        Title: state.SubTitle,
        Body: body
    })

    state.SubTitle := ""
    state.SubBody := []
}

FinalizeCurrentMain(state, items) {
    FinalizeCurrentSub(state)

    if (state.MainTitle = "")
        return

    if (state.SubItems.Length > 0) {
        items.Push({
            Type: "Group",
            Title: state.MainTitle
        })

        for _, sub in state.SubItems {
            items.Push({
                Type: "Snippet",
                Title: sub.Title,
                Body: sub.Body,
                Indent: 1,
                Group: state.MainTitle
            })
        }
    } else {
        body := JoinLines(state.MainBody)
        body := Trim(body, "`r`n")

        items.Push({
            Type: "Snippet",
            Title: state.MainTitle,
            Body: body,
            Indent: 0,
            Group: ""
        })
    }

    state.MainTitle := ""
    state.MainBody := []
    state.SubItems := []
    state.SubTitle := ""
    state.SubBody := []
}

JoinLines(lines) {
    out := ""
    for i, l in lines
        out .= (i = 1 ? "" : "`n") . RTrim(l, "`r`n")
    return out
}

;==================================================
; Sökning
;==================================================
SearchEditChanged(ctrl, *) {
    global gSearchText
    gSearchText := ctrl.Value
    SetTimer(PerformLiveSearch, -180)
}

PerformLiveSearch() {
    if !IsObject(guiSnip)
        return

    RefreshSnippetList()
    RefreshHistoryList()
    RefreshQueueList()
    SelectFirstSearchHit()
}

ClearSearchClicked(btn := "", info := "") {
    global gSearchText, gSearchEdit

    gSearchText := ""

    if IsObject(gSearchEdit)
        gSearchEdit.Value := ""

    RefreshSnippetList()
    RefreshHistoryList()
    RefreshQueueList()
    FocusSearchEditAtEnd()
}

FocusSearchEditAtEnd() {
    global gSearchEdit

    if !IsObject(gSearchEdit)
        return

    try gSearchEdit.Focus()

    len := 0
    try len := StrLen(gSearchEdit.Value)

    try DllCall("user32\SendMessageW", "ptr", gSearchEdit.Hwnd, "uint", 0x00B1, "ptr", len, "ptr", len)
}

ActivateAndFocusMainGui(hwnd) {
    try WinActivate("ahk_id " hwnd)
    Sleep 30
    FocusSearchEditAtEnd()

    ; Markera ev. gammal söktext så att man kan börja skriva en ny sökning direkt
    global gSearchEdit
    if IsObject(gSearchEdit)
        try DllCall("user32\SendMessageW", "ptr", gSearchEdit.Hwnd, "uint", 0x00B1, "ptr", 0, "ptr", -1)
}

QueryMatches(query, haystack) {
    query := Trim(StrLower(query))
    if (query = "")
        return true

    haystack := StrLower(haystack)
    cleanQuery := RegExReplace(query, "\s+", " ")

    for _, term in StrSplit(cleanQuery, " ") {
        if (term = "")
            continue
        if !InStr(haystack, term)
            return false
    }

    return true
}

GetFilteredSnippetResults(query) {
    global SnipTabs
    results := []

    for tabIdx, tab in SnipTabs {
        for itemIdx, item in tab.Items {
            if (item.Type != "Snippet")
                continue

            groupTitle := item.HasOwnProp("Group") ? item.Group : ""
            hay := tab.Title "`n" groupTitle "`n" item.Title "`n" item.Body

            if QueryMatches(query, hay) {
                displayTitle := tab.Title
                if (groupTitle != "")
                    displayTitle .= " > " groupTitle
                displayTitle .= " > " item.Title

                results.Push({
                    RowType: "Snippet",
                    TabIdx: tabIdx,
                    ItemIdx: itemIdx,
                    Title: displayTitle
                })
            }
        }
    }

    return results
}

;==================================================
; Aktiv källa / gemensamma knappar
;==================================================
GuiKeepOpenChanged(state, *) {
    global gKeepGuiOpen
    gKeepGuiOpen := state ? true : false
}

ClipboardActiveClicked(btn := "", info := "") {
    SetActiveSource("clipboard")
}

GetBaseActiveSourceLabel() {
    global gActiveSource

    switch gActiveSource {
        case "snippet":
            return "Snippet"
        case "history":
            return "Historikpost"
        case "queue":
            return "Kö"
        default:
            return "Urklipp"
    }
}

GetPrimaryActionLabel() {
    global gLoginMode, gActiveSource

    if gLoginMode
        return "Kör login-sekvens"

    switch gActiveSource {
        case "snippet":
            return "Infoga"
        case "history":
            return "Infoga"
        case "queue":
            return "Kör kö"
        default:
            return "Klistra in"
    }
}

GetActiveSourceStatusText() {
    global gLoginMode

    text := "Källa: " GetBaseActiveSourceLabel() " | Primär åtgärd: " GetPrimaryActionLabel()

    if gLoginMode
        text .= " | Login-läge aktivt"

    return text
}

SetControlEnabled(ctrl, enabled := true) {
    global gBtnMeta

    if !IsObject(ctrl)
        return

    if gBtnMeta.Has(ctrl.Hwnd) {
        gBtnMeta[ctrl.Hwnd].SoftDisabled := !enabled
        DllCall("InvalidateRect", "ptr", ctrl.Hwnd, "ptr", 0, "int", true)
        DllCall("UpdateWindow", "ptr", ctrl.Hwnd)
        return
    }

    try ctrl.Opt(enabled ? "-Disabled" : "+Disabled")
    try DllCall("InvalidateRect", "ptr", ctrl.Hwnd, "ptr", 0, "int", true)
}

HasSelectedSnippet() {
    global gSelectedSnippetRow, gVisibleSnippets

    return (
        gSelectedSnippetRow >= 1
        && gSelectedSnippetRow <= gVisibleSnippets.Length
        && gVisibleSnippets[gSelectedSnippetRow].RowType = "Snippet"
    )
}

HasSelectedHistory() {
    global gSelectedHistoryRow, gVisibleHistory
    return (gSelectedHistoryRow >= 1 && gSelectedHistoryRow <= gVisibleHistory.Length)
}

HasSelectedQueue() {
    global gSelectedQueueRow, gSendQueue
    return (gSelectedQueueRow >= 1 && gSelectedQueueRow <= gSendQueue.Length)
}

GetSelectedSnippetQueueIndex() {
    global gSelectedSnippetRow, gVisibleSnippets

    if !HasSelectedSnippet()
        return 0

    item := gVisibleSnippets[gSelectedSnippetRow]
    return QueueFindIndexByKey(MakeSnippetQueueKey(item.TabIdx, item.ItemIdx))
}

GetSelectedHistoryQueueIndex() {
    global gSelectedHistoryRow, gVisibleHistory

    if !HasSelectedHistory()
        return 0

    item := gVisibleHistory[gSelectedHistoryRow]
    return QueueFindIndexByKey(MakeHistoryQueueKey(item.File))
}

UpdateRunButtonLabels() {
    global gRunNormalBtn, gRunAutotypeBtn, gRunAsciiBtn, gRunRawBtn
    global gLoginMode, gActiveSource

    lbl1 := "Klistra in"
    lbl2 := "Skriv"
    lbl3 := "ASCII"
    lbl4 := "Råtext"

    if gLoginMode {
        lbl1 := "Kör login"
        lbl2 := "Login skriv"
        lbl3 := "Login ASCII"
        lbl4 := "Login rå"
    } else {
        switch gActiveSource {
            case "snippet":
                lbl1 := "Infoga"
            case "history":
                lbl1 := "Infoga"
            case "queue":
                lbl1 := "Kör kö"
                lbl2 := "Kö skriv"
                lbl3 := "Kö ASCII"
                lbl4 := "Kö rå"
            default:
                lbl1 := "Klistra in"
        }
    }

    if IsObject(gRunNormalBtn)
        SetDarkButtonLabel(gRunNormalBtn, lbl1)
    if IsObject(gRunAutotypeBtn)
        SetDarkButtonLabel(gRunAutotypeBtn, lbl2)
    if IsObject(gRunAsciiBtn)
        SetDarkButtonLabel(gRunAsciiBtn, lbl3)
    if IsObject(gRunRawBtn)
        SetDarkButtonLabel(gRunRawBtn, lbl4)
}

SetActiveSource(source, updatePreview := true) {
    global gActiveSource

    gActiveSource := source
    UpdateActiveSourceUi()

    if !updatePreview
        return

    switch source {
        case "clipboard":
            UpdateClipboardPreview()
        case "snippet":
            UpdateSnippetPreview()
        case "history":
            UpdateHistoryPreview()
        case "queue":
            UpdateQueuePreview()
    }
}

UpdateActiveSourceUi() {
    global gActiveSourceCtrl

    if IsObject(gActiveSourceCtrl)
        gActiveSourceCtrl.Text := GetActiveSourceStatusText()

    UpdateCommonActionButtons()
}

UpdateCommonActionButtons() {
    global gCommonQueueToggleBtn, gHistoryPinBtn, gMoveUpBtn, gMoveDownBtn, gClearQueueBtn
    global gActiveSource, gSelectedHistoryRow, gVisibleHistory, gSendQueue

    qLabel := "Lägg i kö"
    qEnabled := false

    switch gActiveSource {
        case "snippet":
            if HasSelectedSnippet() {
                qEnabled := true
                qLabel := GetSelectedSnippetQueueIndex() ? "Ta bort ur kö" : "Lägg i kö"
            }

        case "history":
            if HasSelectedHistory() {
                histItem := gVisibleHistory[gSelectedHistoryRow]

                if (histItem.Type = "text" || histItem.Type = "image") {
                    qEnabled := true
                    qLabel := GetSelectedHistoryQueueIndex() ? "Ta bort ur kö" : "Lägg i kö"
                } else {
                    qEnabled := false
                    qLabel := "Bara text/bild i kö"
                }
            }

        case "queue":
            qLabel := "Ta bort från kö"
            qEnabled := HasSelectedQueue()
    }

    if IsObject(gCommonQueueToggleBtn) {
        SetDarkButtonLabel(gCommonQueueToggleBtn, qLabel)
        SetControlEnabled(gCommonQueueToggleBtn, qEnabled)
    }

    pLabel := "Fäst post"
    pEnabled := false

    if (gActiveSource = "history" && HasSelectedHistory()) {
        pEnabled := true
        pLabel := gVisibleHistory[gSelectedHistoryRow].Pinned ? "Lossa post" : "Fäst post"
    }

    if IsObject(gHistoryPinBtn) {
        SetDarkButtonLabel(gHistoryPinBtn, pLabel)
        SetControlEnabled(gHistoryPinBtn, pEnabled)
    }

    moveEnabled := false
    if (gActiveSource = "queue" && HasSelectedQueue())
        moveEnabled := true
    else if (gActiveSource = "history" && HasSelectedHistory() && gVisibleHistory[gSelectedHistoryRow].Pinned)
        moveEnabled := true

    if IsObject(gMoveUpBtn)
        SetControlEnabled(gMoveUpBtn, moveEnabled)
    if IsObject(gMoveDownBtn)
        SetControlEnabled(gMoveDownBtn, moveEnabled)
    if IsObject(gClearQueueBtn)
        SetControlEnabled(gClearQueueBtn, gSendQueue.Length > 0)
    if IsObject(gCopyQueueBtn)
        SetControlEnabled(gCopyQueueBtn, gSendQueue.Length > 0)

    UpdateRunButtonLabels()
}

; wasVisible anges när anroparen redan har gömt fönstret (t.ex. medan variabeldialogen visas)
PrepareMainGuiForSend(wasVisible := -1) {
    global gKeepGuiOpen, gUseStoredTarget

    gUseStoredTarget := true

    visibleNow := MainGuiVisible()
    visible := (wasVisible = -1) ? visibleNow : (wasVisible ? true : false)
    keepOpen := (gKeepGuiOpen && visible) ? true : false

    if visibleNow
        HideMainGui()

    EnsureTargetWindowActive()
    return keepOpen
}

FinishGuiAfterSend(keepOpen) {
    global guiSnip, gUseStoredTarget

    gUseStoredTarget := false

    if !keepOpen
        return
    if !IsObject(guiSnip)
        return

    RefreshSnippetList()
    RefreshHistoryList()
    RefreshQueueList()
    RestoreSelectionAfterAction()
    UpdateQueueHeader()
    UpdateHistoryPinButton()
    UpdateActiveSourceUi()

    try guiSnip.Show()
    try SetTimer(ActivateAndFocusMainGui.Bind(guiSnip.Hwnd), -10)
}

RestoreSelectionAfterAction() {
    global gLastRunSource, gLastRunTabIdx, gLastRunItemIdx, gLastRunHistoryFile
    global gSendQueue, gQueueLv, gSelectedQueueRow

    switch gLastRunSource {
        case "snippet":
            SetActiveSource("snippet", false)
            if !SelectSnippetRowByLocation(gLastRunTabIdx, gLastRunItemIdx)
                SetActiveSource("clipboard")

        case "history":
            SetActiveSource("history", false)
            if !SelectHistoryRowByFile(gLastRunHistoryFile)
                SetActiveSource("clipboard")

        case "queue":
            if (gSendQueue.Length > 0 && IsObject(gQueueLv)) {
                SetActiveSource("queue", false)
                gQueueLv.Modify(1, "Select Focus Vis")
                gSelectedQueueRow := 1
                UpdateQueuePreview()
            } else {
                SetActiveSource("clipboard")
            }

        case "clipboard":
            SetActiveSource("clipboard")

        default:
            SetActiveSource("clipboard")
    }
}

CommonRunButtonClicked(mode, btn := "", info := "") {
    global gActiveSource, gLoginMode

    if gLoginMode {
        RunQueue(mode)
        return
    }

    switch gActiveSource {
        case "snippet":
            UseSelectedSnippetMode(mode)
        case "history":
            UseSelectedHistoryMode(mode)
        case "queue":
            RunQueue(mode)
        default:
            UseClipboardMode(mode)
    }
}

CommonQueueToggleClicked(btn := "", info := "") {
    global gActiveSource, gSelectedSnippetRow, gVisibleSnippets
    global gSelectedHistoryRow, gVisibleHistory

    switch gActiveSource {
        case "snippet":
            if (gSelectedSnippetRow < 1 || gSelectedSnippetRow > gVisibleSnippets.Length) {
                ShowMsg "Välj en snippet först."
                return
            }
            ToggleQueueFromSnippetRow(gSelectedSnippetRow)

        case "history":
            if (gSelectedHistoryRow < 1 || gSelectedHistoryRow > gVisibleHistory.Length) {
                ShowMsg "Välj en rad i urklippshistoriken först."
                return
            }
            ToggleQueueFromHistoryRow(gSelectedHistoryRow)

        case "queue":
            RemoveSelectedQueueItem()

        default:
            ShowMsg "Välj först en snippet, historikpost eller köpost."
    }

    UpdateCommonActionButtons()
}

CommonHistoryPinClicked(btn := "", info := "") {
    global gSelectedHistoryRow, gVisibleHistory

    if (gSelectedHistoryRow < 1 || gSelectedHistoryRow > gVisibleHistory.Length) {
        ShowMsg "Välj en rad i urklippshistoriken först."
        return
    }

    ToggleSelectedHistoryPin()
}

;==================================================
; Senast körda källa
;==================================================
SetLastRunClipboard() {
    global gLastRunSource, gLastRunTabIdx, gLastRunItemIdx, gLastRunHistoryFile
    gLastRunSource := "clipboard"
    gLastRunTabIdx := 0
    gLastRunItemIdx := 0
    gLastRunHistoryFile := ""
}

SetLastRunSnippet(tabIdx, itemIdx) {
    global gLastRunSource, gLastRunTabIdx, gLastRunItemIdx, gLastRunHistoryFile
    gLastRunSource := "snippet"
    gLastRunTabIdx := tabIdx
    gLastRunItemIdx := itemIdx
    gLastRunHistoryFile := ""
}

SetLastRunHistory(filePath) {
    global gLastRunSource, gLastRunTabIdx, gLastRunItemIdx, gLastRunHistoryFile
    gLastRunSource := "history"
    gLastRunTabIdx := 0
    gLastRunItemIdx := 0
    gLastRunHistoryFile := filePath
}

SetLastRunQueue() {
    global gLastRunSource, gLastRunTabIdx, gLastRunItemIdx, gLastRunHistoryFile
    gLastRunSource := "queue"
    gLastRunTabIdx := 0
    gLastRunItemIdx := 0
    gLastRunHistoryFile := ""
}

GetQueueHeaderLabel() {
    global gLastRunSource
    return (gLastRunSource = "queue") ? "-> Kö" : "Kö"
}

IsLastRunSnippet(tabIdx, itemIdx) {
    global gLastRunSource, gLastRunTabIdx, gLastRunItemIdx
    return (gLastRunSource = "snippet" && tabIdx = gLastRunTabIdx && itemIdx = gLastRunItemIdx)
}

IsLastRunHistory(filePath) {
    global gLastRunSource, gLastRunHistoryFile
    return (gLastRunSource = "history" && filePath = gLastRunHistoryFile)
}

;==================================================
; Bildpreview / clipboard-bild (ingen PowerShell)
;==================================================
GetImageFileSize(path) {
    w := 0
    h := 0

    try {
        f := FileOpen(path, "r")
        buf := Buffer(32, 0)
        f.RawRead(buf, 32)
        f.Close()

        if (NumGet(buf, 0, "UShort") = 0x4D42) {
            w := NumGet(buf, 18, "Int")
            h := Abs(NumGet(buf, 22, "Int"))
        } else if (NumGet(buf, 0, "UInt") = 0x474E5089) {
            w := (NumGet(buf, 16, "UChar") << 24) | (NumGet(buf, 17, "UChar") << 16) | (NumGet(buf, 18, "UChar") << 8) | NumGet(buf, 19, "UChar")
            h := (NumGet(buf, 20, "UChar") << 24) | (NumGet(buf, 21, "UChar") << 16) | (NumGet(buf, 22, "UChar") << 8) | NumGet(buf, 23, "UChar")
        }
    }

    return (w > 0 && h > 0) ? {W: w, H: h} : 0
}

; Sparar bilden i urklipp som .bmp direkt från CF_DIB (snabbt, ingen PowerShell).
ExportClipboardImageToBmp(filePath) {
    static CF_DIB := 8

    EnsureParentDir(filePath)

    try if FileExist(filePath)
        FileDelete(filePath)

    opened := false
    Loop 10 {
        if DllCall("user32\OpenClipboard", "ptr", 0, "int") {
            opened := true
            break
        }
        Sleep 25
    }

    if !opened
        return false

    ok := false

    try {
        hMem := DllCall("user32\GetClipboardData", "uint", CF_DIB, "ptr")

        if hMem {
            size := DllCall("kernel32\GlobalSize", "ptr", hMem, "uptr")
            pData := DllCall("kernel32\GlobalLock", "ptr", hMem, "ptr")

            if (pData && size > 40) {
                try {
                    hdrSize := NumGet(pData, 0, "UInt")
                    bits := NumGet(pData, 14, "UShort")
                    comp := NumGet(pData, 16, "UInt")
                    clrUsed := NumGet(pData, 32, "UInt")

                    if (hdrSize >= 40 && hdrSize < size) {
                        palette := (bits <= 8) ? (clrUsed ? clrUsed : (1 << bits)) * 4 : clrUsed * 4
                        masks := 0
                        if (hdrSize = 40 && comp = 3)
                            masks := 12
                        else if (hdrSize = 40 && comp = 6)
                            masks := 16

                        fileHdr := Buffer(14, 0)
                        NumPut("UShort", 0x4D42, fileHdr, 0)
                        NumPut("UInt", 14 + size, fileHdr, 2)
                        NumPut("UInt", 14 + hdrSize + palette + masks, fileHdr, 10)

                        f := FileOpen(filePath, "w")
                        f.RawWrite(fileHdr, 14)
                        f.RawWrite(pData, size)
                        f.Close()
                        ok := true
                    }
                }

                DllCall("kernel32\GlobalUnlock", "ptr", hMem)
            }
        }
    }

    DllCall("user32\CloseClipboard")

    if !ok {
        try if FileExist(filePath)
            FileDelete(filePath)
    }

    return ok && FileExist(filePath) ? true : false
}

;==================================================
; Urklippshistorik
;==================================================
MakeHistoryEntryBaseName() {
    return FormatTime(A_Now, "yyyyMMdd_HHmmss") "_" Format("{:010}", A_TickCount) "_" Random(1000, 9999)
}

GetHistoryBasePath(fileOrBase) {
    return RegExReplace(fileOrBase, "(\.preview\.(?:png|bmp)|\.ini|\.txt|\.clip)$")
}

GetHistoryMetaPath(fileOrBase) {
    return GetHistoryBasePath(fileOrBase) ".ini"
}

GetHistoryTextPath(fileOrBase) {
    return GetHistoryBasePath(fileOrBase) ".txt"
}

GetHistoryDataPath(fileOrBase) {
    return GetHistoryBasePath(fileOrBase) ".clip"
}

GetHistoryPreviewImagePath(fileOrBase) {
    return GetHistoryBasePath(fileOrBase) ".preview.bmp"
}

GetCurrentClipboardPreviewPath() {
    global ClipboardHistoryDir
    return ClipboardHistoryDir "\_current_preview.bmp"
}

DeleteHistoryEntryFiles(fileOrBase) {
    base := GetHistoryBasePath(fileOrBase)

    for _, path in [
        base ".ini",
        base ".txt",
        base ".clip",
        base ".preview.png",
        base ".preview.bmp",
        base ".ini.pin",
        base ".txt.pin",
        base ".clip.pin",
        base ".preview.png.pin",
        base ".pin"
    ] {
        try {
            if FileExist(path)
                FileDelete(path)
        }
    }
}

SaveBufferToFile(buf, filePath) {
    EnsureParentDir(filePath)

    f := FileOpen(filePath, "w")
    if !IsObject(f)
        throw Error("Kunde inte öppna fil för skrivning: " filePath)

    f.RawWrite(buf, buf.Size)
    f.Close()
}

BuffersEqual(bufA, bufB) {
    if !IsObject(bufA) || !IsObject(bufB)
        return false

    if (bufA.Size != bufB.Size)
        return false

    return (DllCall("ntdll\RtlCompareMemory"
        , "ptr", bufA.Ptr
        , "ptr", bufB.Ptr
        , "uptr", bufA.Size
        , "uptr") = bufA.Size)
}

ClipboardHasFormat(fmt) {
    return DllCall("user32\IsClipboardFormatAvailable", "uint", fmt, "int") ? true : false
}

ClipboardHasAnyData() {
    try {
        return DllCall("user32\CountClipboardFormats", "int") > 0
    } catch {
        try {
            txt := A_Clipboard
            return (txt != "")
        } catch {
            return false
        }
    }
}

ClipboardHasImage() {
    return ClipboardHasFormat(8) || ClipboardHasFormat(2) || ClipboardHasFormat(17)
}

DetectClipboardType(txt) {
    if ClipboardHasFormat(15)
        return "files"

    if (txt != "")
        return "text"

    if ClipboardHasImage()
        return "image"

    if ClipboardHasAnyData()
        return "binary"

    return ""
}

GetNonTextPreviewByType(type) {
    switch type {
        case "image":
            return "[Bild i urklipp]"
        case "files":
            return "[Filer/mappar i urklipp]"
        default:
            return "[Icke-text i urklipp]"
    }
}

GetClipboardFileListFromText(text) {
    paths := []

    if (text = "")
        return paths

    text := StrReplace(text, "`r`n", "`n")
    text := StrReplace(text, "`r", "`n")

    for _, line in StrSplit(text, "`n") {
        path := Trim(line)
        if (path != "")
            paths.Push(path)
    }

    return paths
}

GetPathLeafName(path) {
    p := RTrim(path, "\/")
    pos1 := InStr(p, "\",, -1)
    pos2 := InStr(p, "/",, -1)
    pos := Max(pos1, pos2)

    return pos ? SubStr(p, pos + 1) : p
}

GetClipboardPathKind(path) {
    exists := FileExist(path)

    if InStr(exists, "D")
        return "Mapp"
    if (exists != "")
        return "Fil"

    if RegExMatch(path, "[\\/]$")
        return "Mapp"

    return "Objekt"
}

BuildFilesPreview(text, maxItems := 3) {
    paths := GetClipboardFileListFromText(text)

    if (paths.Length = 0)
        return "[Filer/mappar i urklipp]"

    names := []
    for i, path in paths {
        if (i > maxItems)
            break

        leaf := GetPathLeafName(path)
        names.Push(leaf != "" ? leaf : path)
    }

    countLabel := paths.Length = 1 ? "1 fil/mapp" : paths.Length " filer/mappar"
    out := "[" countLabel "] " JoinLines(names)

    out := StrReplace(out, "`n", " | ")

    if (paths.Length > maxItems)
        out .= " | +" (paths.Length - maxItems) " till"

    return out
}

BuildFilesDetailText(text) {
    paths := GetClipboardFileListFromText(text)

    if (paths.Length = 0)
        return "[Filer/mappar i urklipp]"

    out := "[Filer/mappar i urklipp]`nAntal: " paths.Length "`n`n"

    for i, path in paths {
        out .= "[" GetClipboardPathKind(path) "] " path
        if (i < paths.Length)
            out .= "`n"
    }

    return out
}

HistNewer(a, b) {
    if (a.Time != b.Time)
        return a.Time > b.Time

    return StrCompare(a.Key, b.Key) > 0
}

GetMostRecentHistoryItem() {
    global gClipHistory

    newest := 0

    for _, item in gClipHistory {
        if (!IsObject(newest) || HistNewer(item, newest))
            newest := item
    }

    return newest
}

ClipboardChanged(DataType) {
    global gIgnoreClipboardChange, gIgnoreClipboardUntil, gClipPending, gClipDataType

    if (gIgnoreClipboardChange || A_TickCount < gIgnoreClipboardUntil)
        return
    if (DataType = 0)
        return

    gClipDataType := DataType
    gClipPending := true
    SetTimer(ProcessClipboardChange, -120)   ; debounce, returnerar direkt
}

ProcessClipboardChange() {
    global gClipPending, gClipBusy, gClipDataType, guiSnip, gActiveSource

    if gClipBusy {
        SetTimer(ProcessClipboardChange, -150)
        return
    }

    gClipBusy := true
    try {
        while gClipPending {
            gClipPending := false
            saved := false
            try saved := SaveClipboardHistorySnapshot(gClipDataType)

            if saved {
                LoadClipboardHistory()
                if MainGuiVisible() {
                    RefreshHistoryList()
                    if (gActiveSource = "clipboard")
                        UpdateClipboardPreview()
                }
            }
        }
    } finally {
        gClipBusy := false
    }
}

SaveClipboardHistorySnapshot(dataType) {
    global ClipboardHistoryDir, gLastClipBuf

    if (dataType = 0)
        return false

    clipData := 0
    displayText := ""

    ; Urklippet kan vara låst/inte renderat än (särskilt via RDP) - försök några gånger
    Loop 8 {
        try {
            clipData := ClipboardAll()
            displayText := A_Clipboard
            if (IsObject(clipData) && clipData.Size > 0)
                break
        }
        clipData := 0
        displayText := ""
        Sleep 100
    }

    if !IsObject(clipData)
        return false

    if (dataType = 1 && displayText = "")
        return false

    type := DetectClipboardType(displayText)
    if (type = "")
        return false

    if (IsObject(gLastClipBuf) && BuffersEqual(clipData, gLastClipBuf))
        return false

    basePath := ClipboardHistoryDir "\" MakeHistoryEntryBaseName()
    metaPath := GetHistoryMetaPath(basePath)
    dataPath := GetHistoryDataPath(basePath)
    textPath := GetHistoryTextPath(basePath)
    imgPath := GetHistoryPreviewImagePath(basePath)

    try {
        SaveBufferToFile(clipData, dataPath)

        if (displayText != "")
            FileAppend(displayText, textPath, "UTF-8")

        preview := ""

        if (type = "image") {
            if ExportClipboardImageToBmp(imgPath) {
                size := GetImageFileSize(imgPath)
                if IsObject(size)
                    preview := "[Bild " size.W "x" size.H "]"
            }
        }

        if (preview = "") {
            if (type = "files" && displayText != "")
                preview := BuildFilesPreview(displayText)
            else if (displayText != "")
                preview := BuildHistoryPreview(displayText)
            else
                preview := GetNonTextPreviewByType(type)
        }

        ; .ini skrivs sist - det är den som gör posten synlig i historiken
        IniWrite(type, metaPath, "Entry", "Type")
        IniWrite(preview, metaPath, "Entry", "Preview")
        IniWrite(A_Now, metaPath, "Entry", "Created")

        gLastClipBuf := clipData
        return true
    } catch {
        DeleteHistoryEntryFiles(basePath)
        return false
    }
}

SaveClipboardHistoryEntry(text) {
    global ClipboardHistoryDir

    if (text = "")
        return

    LoadClipboardHistory()

    latest := GetMostRecentHistoryItem()
    if IsObject(latest) && latest.Type = "text" && latest.Text = text
        return

    basePath := ClipboardHistoryDir "\" MakeHistoryEntryBaseName()
    metaPath := GetHistoryMetaPath(basePath)

    FileAppend(text, GetHistoryTextPath(basePath), "UTF-8")
    IniWrite("text", metaPath, "Entry", "Type")
    IniWrite(BuildHistoryPreview(text), metaPath, "Entry", "Preview")
    IniWrite(A_Now, metaPath, "Entry", "Created")
}

LoadClipboardHistory() {
    global ClipboardHistoryDir, ClipboardRetentionDays, gClipHistory

    static cache := Map()
    newCache := Map()

    gClipHistory := []

    if !InStr(FileExist(ClipboardHistoryDir), "D")
        DirCreate(ClipboardHistoryDir)

    cutoff := DateAdd(A_Now, -ClipboardRetentionDays, "Days")
    rawItems := []

    Loop Files, ClipboardHistoryDir "\*.ini", "F" {
        metaPath := A_LoopFilePath
        fileTime := A_LoopFileTimeModified
        if (fileTime = "")
            continue

        pinned := IsHistoryPinned(metaPath)

        if (!pinned && fileTime < cutoff) {
            DeleteHistoryEntryFiles(metaPath)
            continue
        }

        basePath := GetHistoryBasePath(metaPath)

        ; Tunga fält (ini/text/filkontroller) läses bara när posten är ny eller ändrad
        c := cache.Get(metaPath, 0)
        if !(IsObject(c) && c.Time = fileTime) {
            textPath := GetHistoryTextPath(basePath)
            dataPath := GetHistoryDataPath(basePath)
            imgPath := GetHistoryPreviewImagePath(basePath)
            if (!FileExist(imgPath) && FileExist(basePath ".preview.png"))
                imgPath := basePath ".preview.png"

            type := IniRead(metaPath, "Entry", "Type", FileExist(textPath) ? "text" : "binary")
            preview := IniRead(metaPath, "Entry", "Preview", "")

            text := ""
            if FileExist(textPath) {
                try text := FileRead(textPath, "UTF-8")
                catch
                    text := ""
            }

            ; INI lagras i ANSI - bygg därför förhandsvisningen från UTF-8-texten när den finns
            if (text != "")
                preview := (type = "files") ? BuildFilesPreview(text) : BuildHistoryPreview(text)
            else if (preview = "")
                preview := GetNonTextPreviewByType(type)

            c := {
                Time: fileTime,
                Type: type,
                Preview: preview,
                Text: text,
                HasData: FileExist(dataPath) ? true : false,
                PreviewImage: FileExist(imgPath) ? imgPath : "",
                Exts: (type = "files" && text != "") ? GetFileExtsFromText(text) : []
            }
        }

        newCache[metaPath] := c

        pinOrder := pinned ? GetHistoryPinOrder(metaPath) : 0

        InsertHistorySorted(rawItems, {
            File: metaPath,
            Key: GetPathLeafName(basePath),
            Time: fileTime,
            Text: c.Text,
            Type: c.Type,
            HasData: c.HasData,
            Preview: c.Preview,
            PreviewImage: c.PreviewImage,
            Exts: c.Exts,
            Pinned: pinned,
            PinOrder: pinOrder
        })
    }

    cache := newCache

    Loop Files, ClipboardHistoryDir "\*.txt", "F" {
        txtPath := A_LoopFilePath

        if FileExist(GetHistoryMetaPath(txtPath))
            continue

        fileTime := FileGetTime(txtPath, "M")
        if (fileTime = "")
            continue

        pinned := IsHistoryPinned(txtPath)

        if (!pinned && fileTime < cutoff) {
            try FileDelete(txtPath)
            try FileDelete(GetHistoryPinMarkerPath(txtPath))
            continue
        }

        try text := FileRead(txtPath, "UTF-8")
        catch
            continue

        pinOrder := pinned ? GetHistoryPinOrder(txtPath) : 0

        InsertHistorySorted(rawItems, {
            File: txtPath,
            Key: GetPathLeafName(GetHistoryBasePath(txtPath)),
            Time: fileTime,
            Text: text,
            Type: "text",
            HasData: false,
            Preview: BuildHistoryPreview(text),
            PreviewImage: "",
            Exts: [],
            Pinned: pinned,
            PinOrder: pinOrder
        })
    }

    for _, item in rawItems {
        gClipHistory.Push({
            File: item.File,
            Key: item.Key,
            Time: item.Time,
            Day: GetHistoryDayLabel(item.Time),
            Clock: FormatTime(item.Time, "HH:mm:ss"),
            Preview: item.Preview,
            PreviewImage: item.PreviewImage,
            Text: item.Text,
            Type: item.Type,
            HasData: item.HasData,
            Exts: item.Exts,
            Pinned: item.Pinned,
            PinOrder: item.PinOrder
        })
    }

    NormalizePinOrders()
}

NormalizePinOrders() {
    global gClipHistory

    counter := 0

    for _, item in gClipHistory {
        if !item.Pinned
            continue

        counter += 1

        if (item.PinOrder != counter) {
            SetHistoryPinOrder(item.File, counter)
            item.PinOrder := counter
        }
    }
}

InsertHistorySorted(arr, item) {
    if (arr.Length = 0) {
        arr.Push(item)
        return
    }

    for i, existing in arr {
        if (item.Pinned && !existing.Pinned) {
            arr.InsertAt(i, item)
            return
        }

        if (!item.Pinned && existing.Pinned)
            continue

        if (item.Pinned && existing.Pinned) {
            if (item.PinOrder < existing.PinOrder) {
                arr.InsertAt(i, item)
                return
            }
        } else {
            if HistNewer(item, existing) {
                arr.InsertAt(i, item)
                return
            }
        }
    }

    arr.Push(item)
}

GetHistoryDayLabel(dateTime) {
    today := SubStr(A_Now, 1, 8)
    yesterday := SubStr(DateAdd(A_Now, -1, "Days"), 1, 8)
    itemDay := SubStr(dateTime, 1, 8)

    if (itemDay = today)
        return "Idag"
    if (itemDay = yesterday)
        return "Igår"

    return FormatTime(dateTime, "yyyy-MM-dd")
}

BuildHistoryPreview(text, maxLen := 80) {
    t := StrReplace(text, "`r", " ")
    t := StrReplace(t, "`n", " ")
    t := StrReplace(t, "`t", " ")
    ; Regex-free whitespace collapse (RegExReplace throws PCRE -10 on malformed UTF-16 text)
    while InStr(t, "  ")
        t := StrReplace(t, "  ", " ")
    t := Trim(t)

    if (t = "")
        t := "(tom)"

    if (StrLen(t) > maxLen)
        t := SubStr(t, 1, maxLen - 3) "..."

    return t
}

GetHistoryPinMarkerPath(filePath) {
    return filePath ".pin"
}

IsHistoryPinned(filePath) {
    return FileExist(GetHistoryPinMarkerPath(filePath)) ? true : false
}

GetHistoryPinOrder(filePath) {
    pinFile := GetHistoryPinMarkerPath(filePath)

    if !FileExist(pinFile)
        return 0

    try val := Trim(FileRead(pinFile, "UTF-8"))
    catch
        return 0

    if RegExMatch(val, "^\d+$")
        return val + 0

    return 0
}

SetHistoryPinOrder(filePath, order) {
    pinFile := GetHistoryPinMarkerPath(filePath)
    try FileDelete(pinFile)
    FileAppend(String(order), pinFile, "UTF-8")
}

GetNextPinOrder() {
    global ClipboardHistoryDir
    maxOrder := 0

    Loop Files, ClipboardHistoryDir "\*.pin", "F" {
        try val := Trim(FileRead(A_LoopFilePath, "UTF-8"))
        catch
            continue

        if RegExMatch(val, "^\d+$") {
            n := val + 0
            if (n > maxOrder)
                maxOrder := n
        }
    }

    return maxOrder + 1
}

SetHistoryPinned(filePath, pinned := true) {
    pinFile := GetHistoryPinMarkerPath(filePath)

    if pinned {
        if !FileExist(pinFile)
            FileAppend(String(GetNextPinOrder()), pinFile, "UTF-8")
    } else {
        if FileExist(pinFile)
            FileDelete(pinFile)
    }
}

FindAdjacentPinnedItem(filePath, direction) {
    global gClipHistory

    idx := 0

    for i, it in gClipHistory {
        if (it.File = filePath) {
            idx := i
            break
        }
    }

    if !idx
        return 0

    neighborIdx := idx + direction

    if (neighborIdx < 1 || neighborIdx > gClipHistory.Length)
        return 0

    neighbor := gClipHistory[neighborIdx]

    if !neighbor.Pinned
        return 0

    return neighbor
}

SwapPinOrders(fileA, fileB) {
    orderA := GetHistoryPinOrder(fileA)
    orderB := GetHistoryPinOrder(fileB)

    SetHistoryPinOrder(fileA, orderB)
    SetHistoryPinOrder(fileB, orderA)
}

; direction: -1 = upp, 1 = ner
MoveSelectedHistoryPin(direction) {
    global gSelectedHistoryRow, gVisibleHistory

    row := gSelectedHistoryRow

    if (row < 1 || row > gVisibleHistory.Length) {
        ShowMsg "Välj en fäst rad i urklippshistoriken först."
        return
    }

    item := gVisibleHistory[row]

    if !item.Pinned {
        ShowMsg "Bara fästa poster kan flyttas med Flytta upp / Flytta ner."
        return
    }

    neighbor := FindAdjacentPinnedItem(item.File, direction)
    if !IsObject(neighbor)
        return

    SwapPinOrders(item.File, neighbor.File)

    LoadClipboardHistory()
    RefreshHistoryList()
    SelectHistoryRowByFile(item.File)
}

HistoryItemMatchesQuery(item, query) {
    extra := item.Pinned ? " pinned pin favorit favorite star fäst fast nål " : ""

    switch item.Type {
        case "image":
            extra .= " bild image foto png jpg jpeg screenshot skärmdump "
        case "files":
            extra .= " fil filer mappar files folders "
            for _, e in item.Exts
                extra .= " ." e " " e " "
        case "binary":
            extra .= " binär binary icke-text "
        default:
            extra .= " text "
    }

    hay := item.Day "`n" item.Clock "`n" item.Preview "`n" item.Text "`n" extra
    return QueryMatches(query, hay)
}

RefreshHistoryList() {
    global gHistoryLv, gClipHistory, gVisibleHistory, gSelectedHistoryRow, gSearchText, gPreviewSource, gHistFilter

    if !IsObject(gHistoryLv)
        return

    UpdateHistoryFilterChips()

    gVisibleHistory := []
    gSelectedHistoryRow := 0

    gHistoryLv.Opt("-Redraw")
    gHistoryLv.Delete()

    for _, item in gClipHistory {
        if !HistoryItemMatchesFilter(item, gHistFilter)
            continue
        if (Trim(gSearchText) != "" && !HistoryItemMatchesQuery(item, gSearchText))
            continue

        previewText := IsLastRunHistory(item.File) ? "-> " item.Preview : item.Preview

        gVisibleHistory.Push(item)
        gHistoryLv.Add("", item.Pinned ? "★" : "", item.Day, item.Clock, previewText)
    }

    lvW := 0
    gHistoryLv.GetPos(, , &lvW)

    col1 := 30
    col2 := 82
    col3 := 70
    col4 := Max(lvW - col1 - col2 - col3 - 26, 120)

    gHistoryLv.ModifyCol(1, col1)
    gHistoryLv.ModifyCol(2, col2)
    gHistoryLv.ModifyCol(3, col3)
    gHistoryLv.ModifyCol(4, col4)
    gHistoryLv.Opt("+Redraw")

    if (gPreviewSource = "history")
        ClearSharedPreview("history")

    UpdateHistoryPinButton()
}

HistoryListSelect(ctrl, row, selected) {
    global gSelectedHistoryRow

    if selected {
        gSelectedHistoryRow := row
        SetActiveSource("history", false)
    }
    else if (gSelectedHistoryRow = row)
        gSelectedHistoryRow := 0

    UpdateHistoryPinButton()
    UpdateHistoryPreview()
}

HistoryListClick(ctrl, row) {
    SetActiveSource("history", false)

    if !GetKeyState("Ctrl", "P")
        return
    if (row <= 0)
        return

    ToggleQueueFromHistoryRow(row)
}

HistoryListDoubleClick(ctrl, row) {
    global gSelectedHistoryRow, gVisibleHistory

    if (row <= 0)
        return

    gSelectedHistoryRow := row
    SetActiveSource("history", false)
    UpdateHistoryPinButton()
    UpdateHistoryPreview()

    item := gVisibleHistory[row]
    UseSelectedHistoryMode(item.Type = "text" ? "raw" : "normal")
}

UpdateHistoryPreview() {
    global gSelectedHistoryRow, gVisibleHistory

    if (gSelectedHistoryRow < 1 || gSelectedHistoryRow > gVisibleHistory.Length) {
        ClearSharedPreview("history")
        return
    }

    item := gVisibleHistory[gSelectedHistoryRow]

    if (item.Type = "image" && item.PreviewImage != "" && FileExist(item.PreviewImage))
        SetSharedPreviewImage(item.PreviewImage, "history", item.Preview)
    else if (item.Type = "text")
        SetSharedPreview(item.Text, "history")
    else if (item.Type = "files")
        SetSharedPreview(item.Text != "" ? BuildFilesDetailText(item.Text) : item.Preview, "history")
    else
        SetSharedPreview(item.Preview, "history")
}

RestoreHistoryItemClipboard(item) {
    dataPath := GetHistoryDataPath(item.File)

    ; Exakt återställning (alla format, inkl. bilder) från sparad ClipboardAll-data
    if (item.HasData && FileExist(dataPath)) {
        try raw := FileRead(dataPath, "RAW")
        catch {
            ShowMsg "Kunde inte läsa den sparade clipboard-posten."
            return false
        }

        SetClipboardAnySilently(raw, false)
        Sleep 80
        return true
    }

    if (item.Type = "text") {
        SetClipboardAnySilently(item.Text, true)
        return true
    }

    ShowMsg "Det finns ingen sparad clipboard-data för den här posten."
    return false
}

RunHistoryItem(item, mode) {
    if (item.Type != "text") {
        if (mode != "normal") {
            ShowMsg "Den här historikposten är inte text. Använd 'Klistra in' för att återställa den."
            return
        }

        if RestoreHistoryItemClipboard(item)
            PasteCurrentClipboard()
        return
    }

    text := item.Text

    if (mode = "normal") {
        if item.HasData {
            if RestoreHistoryItemClipboard(item)
                PasteCurrentClipboard()
        } else {
            PasteText(text)
        }
        return
    }

    if (text = "") {
        ShowMsg "Historikposten är tom!"
        return
    }

    if (mode = "raw")
        SendDirect_Raw(text)
    else if (mode = "autotype")
        SendDirect_Autotype(text)
    else if (mode = "ascii")
        SendDirect_ASCII(text)
}

UseSelectedHistoryMode(mode) {
    global gSelectedHistoryRow, gVisibleHistory

    row := gSelectedHistoryRow

    if (row < 1 || row > gVisibleHistory.Length) {
        ShowMsg "Välj en rad i urklippshistoriken först."
        return
    }

    item := gVisibleHistory[row]

    if (item.Type != "text" && mode != "normal") {
        ShowMsg "Bilder och annan icke-text kan bara köras med 'Klistra in'."
        return
    }

    SetLastRunHistory(item.File)

    keepOpen := PrepareMainGuiForSend()
    try RunHistoryItem(item, mode)
    finally FinishGuiAfterSend(keepOpen)
}

ToggleSelectedHistoryPin(btn := "", info := "") {
    global gSelectedHistoryRow, gVisibleHistory

    row := gSelectedHistoryRow

    if (row < 1 || row > gVisibleHistory.Length) {
        ShowMsg "Välj en rad i urklippshistoriken först."
        return
    }

    item := gVisibleHistory[row]
    filePath := item.File
    newPinned := !item.Pinned

    SetHistoryPinned(filePath, newPinned)
    LoadClipboardHistory()
    RefreshHistoryList()
    SelectHistoryRowByFile(filePath)
}

SelectHistoryRowByFile(filePath) {
    global gHistoryLv, gVisibleHistory, gSelectedHistoryRow

    if !IsObject(gHistoryLv)
        return false

    found := false

    for i, item in gVisibleHistory {
        if (item.File = filePath) {
            gHistoryLv.Modify(i, "Select Focus Vis")
            gSelectedHistoryRow := i
            found := true
            break
        }
    }

    if found
        SetActiveSource("history", false)

    UpdateHistoryPinButton()
    UpdateHistoryPreview()
    return found
}

UpdateHistoryPinButton() {
    UpdateCommonActionButtons()
}

;==================================================
; Urklippshistorik - filterknappar (Alla / Text / Bilder / Filer / Annat + filändelser)
;==================================================
IsImageExt(ext) {
    return InStr(" png jpg jpeg gif bmp webp tif tiff heic ico svg jfif ", " " StrLower(ext) " ") ? true : false
}

; Unika filändelser (gemener) för sökvägarna i en fil/mapp-post. Mappar hoppas över.
GetFileExtsFromText(text) {
    exts := []
    seen := Map()

    for _, path in GetClipboardFileListFromText(text) {
        if RegExMatch(path, "[\\/]$")
            continue

        ext := ""
        SplitPath(path, , , &ext)
        ext := StrLower(ext)

        if (ext = "" || StrLen(ext) > 10 || seen.Has(ext))
            continue

        seen[ext] := true
        exts.Push(ext)
    }

    return exts
}

HistoryItemMatchesFilter(item, filter) {
    switch filter {
        case "all", "":
            return true
        case "text":
            return item.Type = "text"
        case "image":
            if (item.Type = "image")
                return true
            if (item.Type = "files") {
                for _, e in item.Exts {
                    if IsImageExt(e)
                        return true
                }
            }
            return false
        case "files":
            return item.Type = "files"
        case "other":
            return !(item.Type = "text" || item.Type = "image" || item.Type = "files")
    }

    if (SubStr(filter, 1, 4) = "ext:" && item.Type = "files") {
        wanted := SubStr(filter, 5)
        for _, e in item.Exts {
            if (e = wanted)
                return true
        }
    }

    return false
}

; Alla filändelser i historiken, flest först
GetHistoryExtensionCounts() {
    global gClipHistory

    counts := Map()

    for _, item in gClipHistory {
        if (item.Type != "files")
            continue

        for _, e in item.Exts
            counts[e] := counts.Get(e, 0) + 1
    }

    arr := []

    for e, n in counts {
        pos := arr.Length + 1

        for i, x in arr {
            if (n > x.Count) {
                pos := i
                break
            }
        }

        arr.InsertAt(pos, {Ext: e, Count: n})
    }

    return arr
}

SetChipSelected(btn, selected) {
    global gBtnMeta

    if (!IsObject(btn) || !gBtnMeta.Has(btn.Hwnd))
        return

    if (gBtnMeta[btn.Hwnd].Selected = (selected ? true : false))
        return

    gBtnMeta[btn.Hwnd].Selected := selected ? true : false
    DllCall("InvalidateRect", "ptr", btn.Hwnd, "ptr", 0, "int", true)
}

SetChipLabel(btn, label) {
    global gBtnMeta

    if (IsObject(btn) && gBtnMeta.Has(btn.Hwnd) && gBtnMeta[btn.Hwnd].Label == label)
        return

    SetDarkButtonLabel(btn, label)
}

SetChipVisible(btn, visible) {
    if !IsObject(btn)
        return

    try {
        if (btn.Visible != (visible ? true : false))
            btn.Visible := visible ? true : false
    }
}

; Skapar filterknapparna i rubrikraden efter "Urklippshistorik". Ändelseknapparna är en
; fast pool (så många som får plats) som fylls med de vanligaste filändelserna -
; resten hamnar under "Fler".
BuildHistoryFilterChips(x, y, h, availW, theme) {
    global guiSnip, gHistChips, gHistExtSlots, gHistMoreBtn, gHistChipHwnds, UiFont

    gHistChips := []
    gHistExtSlots := []
    gHistMoreBtn := 0
    gHistChipHwnds := Map()

    guiSnip.SetFont("s9", UiFont)

    cx := x
    for _, d in [["Alla", "all", 36], ["Text", "text", 40], ["Bilder", "image", 48], ["Filer", "files", 40], ["Annat", "other", 48]] {
        btn := AddDarkButton(guiSnip, "x" cx " y" y " w" d[3] " h" h, d[1], theme, HistoryFilterChipClicked.Bind(d[2]), "tab")
        gHistChips.Push({Btn: btn, Filter: d[2]})
        gHistChipHwnds[btn.Hwnd] := true
        cx += d[3] + 4
    }

    cx += 4
    slotCount := Max(0, Floor((x + availW - cx - 48) / 54))
    Loop slotCount {
        btn := AddDarkButton(guiSnip, "x" cx " y" y " w50 h" h, "", theme, HistoryExtSlotClicked.Bind(A_Index), "tab")
        btn.Visible := false
        gHistExtSlots.Push({Btn: btn, Filter: ""})
        gHistChipHwnds[btn.Hwnd] := true
        cx += 54
    }

    gHistMoreBtn := AddDarkButton(guiSnip, "x" cx " y" y " w48 h" h, "Fler ▾", theme, HistoryMoreClicked, "tab")
    gHistMoreBtn.Visible := false
    gHistChipHwnds[gHistMoreBtn.Hwnd] := true

    guiSnip.SetFont("s10", UiFont)
}

UpdateHistoryFilterChips() {
    global gHistChips, gHistExtSlots, gHistExtOverflow, gHistMoreBtn, gHistFilter

    exts := GetHistoryExtensionCounts()

    ; vald filändelse som inte längre finns i historiken -> tillbaka till Alla
    if (SubStr(gHistFilter, 1, 4) = "ext:") {
        found := false
        for _, e in exts {
            if (("ext:" e.Ext) = gHistFilter) {
                found := true
                break
            }
        }
        if !found
            gHistFilter := "all"
    }

    for _, chip in gHistChips
        SetChipSelected(chip.Btn, chip.Filter = gHistFilter)

    for i, slot in gHistExtSlots {
        if (i <= exts.Length) {
            slot.Filter := "ext:" exts[i].Ext
            SetChipLabel(slot.Btn, "." exts[i].Ext)
            SetChipSelected(slot.Btn, slot.Filter = gHistFilter)
            SetChipVisible(slot.Btn, true)
        } else {
            slot.Filter := ""
            SetChipVisible(slot.Btn, false)
        }
    }

    gHistExtOverflow := []
    activeInOverflow := ""

    Loop exts.Length - gHistExtSlots.Length {
        e := exts[gHistExtSlots.Length + A_Index]
        gHistExtOverflow.Push(e)
        if (("ext:" e.Ext) = gHistFilter)
            activeInOverflow := e.Ext
    }

    if !IsObject(gHistMoreBtn)
        return

    if (gHistExtOverflow.Length > 0) {
        SetChipLabel(gHistMoreBtn, (activeInOverflow != "") ? "." activeInOverflow " ▾" : "Fler ▾")
        SetChipSelected(gHistMoreBtn, activeInOverflow != "")
        SetChipVisible(gHistMoreBtn, true)
    } else {
        SetChipVisible(gHistMoreBtn, false)
    }
}

SetHistoryFilter(filter, *) {
    global gHistFilter

    gHistFilter := filter
    RefreshHistoryList()
    FocusSearchEditAtEnd()
}

; Klick på det redan valda filtret återgår till Alla
ToggleHistoryFilter(filter) {
    global gHistFilter
    SetHistoryFilter((filter = gHistFilter) ? "all" : filter)
}

HistoryFilterChipClicked(filter, btn := "", info := "") {
    ToggleHistoryFilter(filter)
}

HistoryExtSlotClicked(idx, btn := "", info := "") {
    global gHistExtSlots

    if (idx < 1 || idx > gHistExtSlots.Length || gHistExtSlots[idx].Filter = "")
        return

    ToggleHistoryFilter(gHistExtSlots[idx].Filter)
}

HistoryMoreClicked(btn := "", info := "") {
    global gHistExtOverflow, gHistFilter

    if (gHistExtOverflow.Length = 0)
        return

    m := Menu()

    for _, e in gHistExtOverflow {
        name := "." e.Ext "`t" e.Count
        m.Add(name, SetHistoryFilter.Bind("ext:" e.Ext))
        if (("ext:" e.Ext) = gHistFilter)
            m.Check(name)
    }

    if (SubStr(gHistFilter, 1, 4) = "ext:") {
        m.Add()
        m.Add("Visa alla", SetHistoryFilter.Bind("all"))
    }

    m.Show()
}

;==================================================
; Delad preview-ruta
;==================================================
SetSharedPreview(text, source) {
    global gPreviewEdit, gPreviewPic, gPreviewSource, gPreviewMode

    ; Förhandsvisningen visar alltid hela texten

    gPreviewSource := source
    gPreviewMode := "text"

    if IsObject(gPreviewPic) {
        try gPreviewPic.Opt("+Hidden")
        try gPreviewPic.Value := ""
    }

    if IsObject(gPreviewEdit) {
        try gPreviewEdit.Opt("-Hidden")

        ; ta bort textfältets egen längdgräns (standard ca 32 000 tecken)
        try DllCall("user32\SendMessageW", "ptr", gPreviewEdit.Hwnd, "uint", 0x00C5, "ptr", 0, "ptr", 0)

        gPreviewEdit.Opt("-Redraw")
        gPreviewEdit.Value := text
        gPreviewEdit.Opt("+Redraw")
    }
}

SetSharedPreviewImage(imagePath, source, fallbackText := "[Bild]") {
    global gPreviewEdit, gPreviewPic, gPreviewSource, gPreviewMode, gPreviewBox

    if (imagePath = "" || !FileExist(imagePath) || !IsObject(gPreviewPic) || !IsObject(gPreviewBox)) {
        SetSharedPreview(fallbackText, source)
        return
    }

    dispW := gPreviewBox.W
    dispH := gPreviewBox.H

    ; Behåll proportioner och förstora aldrig över originalstorleken
    size := GetImageFileSize(imagePath)
    if IsObject(size) {
        scale := Min(1, (gPreviewBox.W - 2) / size.W, (gPreviewBox.H - 2) / size.H)
        dispW := Max(1, Floor(size.W * scale))
        dispH := Max(1, Floor(size.H * scale))
    }

    try {
        gPreviewPic.Opt("+Hidden")
        gPreviewPic.Move(gPreviewBox.X, gPreviewBox.Y, dispW, dispH)
        gPreviewPic.Value := "*w" dispW " *h" dispH " " imagePath
    } catch {
        SetSharedPreview(fallbackText, source)
        return
    }

    gPreviewSource := source
    gPreviewMode := "image"

    if IsObject(gPreviewEdit)
        try gPreviewEdit.Opt("+Hidden")

    try gPreviewPic.Opt("-Hidden")
}

ClearSharedPreview(source := "") {
    global gPreviewEdit, gPreviewPic, gPreviewSource, gPreviewMode

    if (source != "" && gPreviewSource != source)
        return

    gPreviewSource := ""
    gPreviewMode := "text"

    if IsObject(gPreviewPic) {
        try gPreviewPic.Opt("+Hidden")
        try gPreviewPic.Value := ""
    }

    if IsObject(gPreviewEdit) {
        try gPreviewEdit.Opt("-Hidden")
        gPreviewEdit.Value := ""
    }
}

; Läser urklippet EN gång (varje läsning kan vara långsam via RDP eller med stort innehåll)
UpdateClipboardPreview() {
    txt := ""
    try txt := A_Clipboard

    switch DetectClipboardType(txt) {
        case "image":
            imgPath := GetCurrentClipboardPreviewPath()
            if ExportClipboardImageToBmp(imgPath)
                SetSharedPreviewImage(imgPath, "clipboard", "[Bild i urklipp]")
            else
                SetSharedPreview("[Bild i urklipp]", "clipboard")

        case "files":
            SetSharedPreview((txt != "") ? BuildFilesDetailText(txt) : "[Filer/mappar i urklipp]", "clipboard")

        case "binary":
            SetSharedPreview("[Icke-text i urklipp]", "clipboard")

        default:
            SetSharedPreview(txt, "clipboard")
    }
}

; Körs strax efter att fönstret visats, så att öppningen aldrig väntar på urklippet
DeferredClipboardPreview() {
    global gActiveSource

    if (MainGuiVisible() && gActiveSource = "clipboard")
        UpdateClipboardPreview()
}

;==================================================
; Snippet-lista
;==================================================
RefreshSnippetList() {
    global gSnipLv, gVisibleSnippets, gSelectedSnippetRow, gSearchText, gSelectedTab, SnipTabs, gSnippetHeaderCtrl, gPreviewSource

    if !IsObject(gSnipLv)
        return

    gVisibleSnippets := []
    gSelectedSnippetRow := 0

    if IsObject(gSnippetHeaderCtrl) {
        if (Trim(gSearchText) != "")
            gSnippetHeaderCtrl.Text := "Sökresultat i alla flikar"
        else
            gSnippetHeaderCtrl.Text := "Snippets - " SnipTabs[gSelectedTab].Title
    }

    gSnipLv.Opt("-Redraw")
    gSnipLv.Delete()

    if (Trim(gSearchText) != "") {
        results := GetFilteredSnippetResults(gSearchText)

        for _, res in results {
            displayTitle := res.Title
            if IsLastRunSnippet(res.TabIdx, res.ItemIdx)
                displayTitle := "-> " displayTitle

            row := {
                RowType: "Snippet",
                TabIdx: res.TabIdx,
                ItemIdx: res.ItemIdx,
                Title: res.Title
            }

            gVisibleSnippets.Push(row)
            gSnipLv.Add("", displayTitle)
        }
    } else {
        items := SnipTabs[gSelectedTab].Items

        for itemIdx, item in items {
            if (item.Type = "Group") {
                row := {
                    RowType: "Group",
                    Title: item.Title
                }
                gVisibleSnippets.Push(row)
                gSnipLv.Add("", "▼ " item.Title)
            } else {
                title := item.Indent ? "    " item.Title : item.Title

                if IsLastRunSnippet(gSelectedTab, itemIdx)
                    title := "-> " title

                row := {
                    RowType: "Snippet",
                    TabIdx: gSelectedTab,
                    ItemIdx: itemIdx,
                    Title: item.Title
                }

                gVisibleSnippets.Push(row)
                gSnipLv.Add("", title)
            }
        }
    }

    lvW := 0
    gSnipLv.GetPos(, , &lvW)
    gSnipLv.ModifyCol(1, Max(lvW - 25, 120))
    gSnipLv.Opt("+Redraw")

    if (gPreviewSource = "snippet")
        ClearSharedPreview("snippet")

    UpdateCommonActionButtons()
}

SnippetListSelect(ctrl, row, selected) {
    global gSelectedSnippetRow

    if selected {
        gSelectedSnippetRow := row
        SetActiveSource("snippet", false)
    }
    else if (gSelectedSnippetRow = row)
        gSelectedSnippetRow := 0

    UpdateSnippetPreview()
    UpdateCommonActionButtons()
}

SnippetListClick(ctrl, row) {
    SetActiveSource("snippet", false)

    if !GetKeyState("Ctrl", "P")
        return
    if (row <= 0)
        return

    ToggleQueueFromSnippetRow(row)
}

SnippetListDoubleClick(ctrl, row) {
    global gSelectedSnippetRow

    if (row <= 0)
        return

    gSelectedSnippetRow := row
    SetActiveSource("snippet", false)
    UpdateSnippetPreview()
    UseSelectedSnippetMode("raw")
}

UpdateSnippetPreview() {
    global gSelectedSnippetRow, gVisibleSnippets, SnipTabs

    if (gSelectedSnippetRow < 1 || gSelectedSnippetRow > gVisibleSnippets.Length) {
        ClearSharedPreview("snippet")
        return
    }

    item := gVisibleSnippets[gSelectedSnippetRow]

    if (item.RowType != "Snippet") {
        ClearSharedPreview("snippet")
        return
    }

    text := SnipTabs[item.TabIdx].Items[item.ItemIdx].Body
    SetSharedPreview(text, "snippet")
}

SelectSnippetRowByLocation(tabIdx, itemIdx) {
    global gSnipLv, gVisibleSnippets, gSelectedSnippetRow

    if !IsObject(gSnipLv)
        return false

    for i, row in gVisibleSnippets {
        if (row.RowType = "Snippet" && row.TabIdx = tabIdx && row.ItemIdx = itemIdx) {
            gSnipLv.Modify(i, "Select Focus Vis")
            gSelectedSnippetRow := i
            SetActiveSource("snippet", false)
            UpdateSnippetPreview()
            return true
        }
    }

    return false
}

UseSelectedSnippetMode(mode) {
    global gSelectedSnippetRow, gVisibleSnippets, SnipTabs, guiSnip

    row := gSelectedSnippetRow

    if (row < 1 || row > gVisibleSnippets.Length) {
        ShowMsg "Välj en snippet i listan först."
        return
    }

    item := gVisibleSnippets[row]

    if (item.RowType != "Snippet") {
        ShowMsg "Den raden är bara en grupp/rubrik."
        return
    }

    text := SnipTabs[item.TabIdx].Items[item.ItemIdx].Body

    wasVisible := MainGuiVisible()
    HideMainGui()

    cancelled := false
    text := FillSnippetVariables(text, &cancelled, "Fyll i variabler")

    if cancelled {
        ReshowMainGui(wasVisible)
        return
    }

    SetLastRunSnippet(item.TabIdx, item.ItemIdx)

    keepOpen := PrepareMainGuiForSend(wasVisible)
    try SendSnippet(text, mode, true)
    finally FinishGuiAfterSend(keepOpen)
}

;==================================================
; Kö-funktioner
;==================================================
QueueClearAfterRunChanged(state, *) {
    global gQueueClearAfterRun
    gQueueClearAfterRun := state ? true : false
}

LoginModeChanged(state, *) {
    global gLoginMode
    gLoginMode := state ? true : false
    UpdateActiveSourceUi()
}

UpdateQueueHeader() {
    global gQueueHeaderCtrl
    if IsObject(gQueueHeaderCtrl)
        gQueueHeaderCtrl.Text := GetQueueHeaderLabel()
}

MakeSnippetQueueKey(tabIdx, itemIdx) {
    return "S|" tabIdx "|" itemIdx
}

MakeHistoryQueueKey(filePath) {
    return "H|" filePath
}

QueueFindIndexByKey(key) {
    global gSendQueue
    for i, item in gSendQueue {
        if (item.Key = key)
            return i
    }
    return 0
}

GetSnippetQueueLabel(tabIdx, itemIdx) {
    global SnipTabs
    item := SnipTabs[tabIdx].Items[itemIdx]
    label := SnipTabs[tabIdx].Title
    if (item.HasOwnProp("Group") && item.Group != "")
        label .= " > " item.Group
    label .= " > " item.Title
    return label
}

AddQueueItem(item) {
    global gSendQueue
    gSendQueue.Push(item)
}

RemoveQueueItemByIndex(idx) {
    global gSendQueue
    if (idx >= 1 && idx <= gSendQueue.Length)
        gSendQueue.RemoveAt(idx)
}

ClearQueueData() {
    global gSendQueue, gSelectedQueueRow, gPreviewSource

    gSendQueue := []
    gSelectedQueueRow := 0

    if (gPreviewSource = "queue")
        ClearSharedPreview("queue")
}

ToggleQueueFromSnippetRow(row) {
    global gVisibleSnippets, SnipTabs

    if (row < 1 || row > gVisibleSnippets.Length)
        return

    item := gVisibleSnippets[row]
    if (item.RowType != "Snippet")
        return

    key := MakeSnippetQueueKey(item.TabIdx, item.ItemIdx)
    idx := QueueFindIndexByKey(key)

    if idx {
        RemoveQueueItemByIndex(idx)
    } else {
        label := GetSnippetQueueLabel(item.TabIdx, item.ItemIdx)
        text := SnipTabs[item.TabIdx].Items[item.ItemIdx].Body

        AddQueueItem({
            Key: key,
            SourceType: "snippet",
            Kind: "text",
            Label: label,
            Text: text,
            Image: ""
        })
    }

    RefreshQueueList()
}

ToggleQueueFromHistoryRow(row) {
    global gVisibleHistory

    if (row < 1 || row > gVisibleHistory.Length)
        return

    item := gVisibleHistory[row]

    if (item.Type = "image") {
        if (item.PreviewImage = "" || !FileExist(item.PreviewImage)) {
            ShowMsg "Bilden saknar sparad förhandsbild och kan därför inte läggas i kö."
            return
        }
    } else if (item.Type != "text") {
        ShowMsg "Bara text och bilder kan läggas i kö."
        return
    }

    key := MakeHistoryQueueKey(item.File)
    idx := QueueFindIndexByKey(key)

    if idx {
        RemoveQueueItemByIndex(idx)
    } else {
        AddQueueItem({
            Key: key,
            SourceType: "history",
            Kind: (item.Type = "image") ? "image" : "text",
            Label: item.Day " " item.Clock " > " item.Preview,
            Text: item.Text,
            Image: (item.Type = "image") ? item.PreviewImage : ""
        })
    }

    RefreshQueueList()
}

RefreshQueueList() {
    global gQueueLv, gSendQueue, gSelectedQueueRow, gPreviewSource

    if !IsObject(gQueueLv)
        return

    gSelectedQueueRow := 0

    gQueueLv.Opt("-Redraw")
    gQueueLv.Delete()

    for i, item in gSendQueue {
        src := (item.SourceType = "snippet") ? "Snippet" : (QueueItemIsImage(item) ? "Bild" : "Historik")
        gQueueLv.Add("", i, src, item.Label)
    }

    lvW := 0
    gQueueLv.GetPos(, , &lvW)

    col1 := 40
    col2 := 76
    col3 := Max(lvW - col1 - col2 - 26, 120)

    gQueueLv.ModifyCol(1, col1)
    gQueueLv.ModifyCol(2, col2)
    gQueueLv.ModifyCol(3, col3)
    gQueueLv.Opt("+Redraw")

    if (gPreviewSource = "queue")
        ClearSharedPreview("queue")

    UpdateQueueHeader()
    UpdateCommonActionButtons()
}

QueueListSelect(ctrl, row, selected) {
    global gSelectedQueueRow

    if selected {
        gSelectedQueueRow := row
        SetActiveSource("queue", false)
    }
    else if (gSelectedQueueRow = row)
        gSelectedQueueRow := 0

    UpdateQueuePreview()
    UpdateCommonActionButtons()
}

QueueListClick(ctrl, row) {
    SetActiveSource("queue", false)
}

QueueListDoubleClick(ctrl, row) {
    global gSelectedQueueRow

    if (row <= 0)
        return

    gSelectedQueueRow := row
    SetActiveSource("queue", false)
    RemoveSelectedQueueItem()
}

UpdateQueuePreview() {
    global gSelectedQueueRow, gSendQueue

    if (gSelectedQueueRow < 1 || gSelectedQueueRow > gSendQueue.Length) {
        ClearSharedPreview("queue")
        return
    }

    item := gSendQueue[gSelectedQueueRow]

    if QueueItemIsImage(item)
        SetSharedPreviewImage(item.Image, "queue", item.Label)
    else
        SetSharedPreview(item.Text, "queue")
}

RemoveSelectedQueueItem(btn := "", info := "") {
    global gSelectedQueueRow, gSendQueue

    if (gSelectedQueueRow < 1 || gSelectedQueueRow > gSendQueue.Length) {
        ShowMsg "Välj en rad i kön först."
        return
    }

    gSendQueue.RemoveAt(gSelectedQueueRow)
    gSelectedQueueRow := 0
    RefreshQueueList()
    ClearSharedPreview("queue")
}

ClearQueueClicked(btn := "", info := "") {
    ClearQueueData()
    RefreshQueueList()
}

; direction: -1 = upp, 1 = ner
CommonMoveClicked(direction, btn := "", info := "") {
    global gActiveSource

    switch gActiveSource {
        case "queue":
            MoveSelectedQueue(direction)
        case "history":
            MoveSelectedHistoryPin(direction)
        default:
            ShowMsg "Välj en rad i kön eller en fäst historikpost för att flytta den."
    }
}

MoveSelectedQueue(direction) {
    global gSendQueue, gSelectedQueueRow, gQueueLv

    row := gSelectedQueueRow
    target := row + direction

    if (row < 1 || row > gSendQueue.Length || target < 1 || target > gSendQueue.Length)
        return

    temp := gSendQueue[target]
    gSendQueue[target] := gSendQueue[row]
    gSendQueue[row] := temp

    RefreshQueueList()
    try gQueueLv.Modify(target, "Select Focus Vis")
    gSelectedQueueRow := target
    SetActiveSource("queue", false)
    UpdateQueuePreview()
}

JoinQueueParts(parts) {
    out := ""
    for i, part in parts
        out .= (i = 1 ? "" : "`n") . part
    return out
}

QueueItemIsImage(item) {
    return (item.HasOwnProp("Kind") && item.Kind = "image") ? true : false
}

QueueHasImages() {
    global gSendQueue

    for _, item in gSendQueue {
        if QueueItemIsImage(item)
            return true
    }

    return false
}

; Fyller i snippetvariabler och returnerar köns delar i ordning:
;   {Kind: "text", Text, Source} eller {Kind: "image", Path, Source}
BuildQueueParts(&cancelled := false) {
    global gSendQueue

    cancelled := false
    out := []

    for _, item in gSendQueue {
        if QueueItemIsImage(item) {
            out.Push({Kind: "image", Path: item.Image, Source: item.SourceType})
            continue
        }

        part := item.Text

        if (item.SourceType = "snippet") {
            c := false
            part := FillSnippetVariables(part, &c, "Fyll i variabler")
            if c {
                cancelled := true
                return out
            }
        }

        out.Push({Kind: "text", Text: part, Source: item.SourceType})
    }

    return out
}

QueueNeedsVariableDialog() {
    global gSendQueue

    for _, item in gSendQueue {
        if (item.SourceType = "snippet" && (InStr(item.Text, "{{") || InStr(item.Text, "[[")))
            return true
    }

    return false
}

; Knappen "Kopiera" vid kön: lägger text + bilder i urklipp som ett meddelande
CopyQueueClicked(btn := "", info := "") {
    global gSendQueue, gActiveSource

    if (gSendQueue.Length = 0) {
        ShowMsg "Kön är tom."
        return
    }

    needsDialog := QueueNeedsVariableDialog()
    wasVisible := MainGuiVisible()

    if needsDialog
        HideMainGui()

    cancelled := false
    parts := BuildQueueParts(&cancelled)

    if needsDialog
        ReshowMainGui(wasVisible)

    if cancelled
        return

    res := SetRichClipboard(parts)

    if !res.Ok {
        ShowMsg res.Error
        return
    }

    ShowQuickTip("Kopierat: " DescribeRichResult(res))

    if (gActiveSource = "clipboard")
        UpdateClipboardPreview()
}

RunQueue(mode) {
    global gSendQueue, guiSnip, gQueueClearAfterRun, gLoginMode, gLoginModeChk

    if (gSendQueue.Length = 0) {
        ShowMsg "Kön är tom."
        return
    }

    hasImages := QueueHasImages()

    if (hasImages && (mode != "normal" || gLoginMode)) {
        ShowMsg "Kön innehåller bilder. Text och bilder kan bara skickas tillsammans med 'Klistra in' (eller knappen 'Kopiera' vid kön) - inte som login, Skriv, ASCII eller Råtext."
        return
    }

    wasVisible := MainGuiVisible()
    HideMainGui()

    cancelled := false
    richParts := BuildQueueParts(&cancelled)

    if cancelled {
        ReshowMainGui(wasVisible)
        return
    }

    parts := []
    for _, p in richParts {
        if (p.Kind = "text")
            parts.Push(p.Text)
    }

    SetLastRunQueue()

    if gQueueClearAfterRun
        ClearQueueData()

    keepOpen := PrepareMainGuiForSend(wasVisible)

    try {
        if hasImages {
            PasteRichParts(richParts)
        } else if gLoginMode {
            SendLoginSequence(parts, mode)
            gLoginMode := false
            SetToggle(gLoginModeChk, false)
        } else {
            SendSnippet(JoinQueueParts(parts), mode, true)
        }
    } finally {
        FinishGuiAfterSend(keepOpen)
    }
}

SendLoginSequence(parts, mode, useTempClipboard := true) {
    global abortScript

    if (parts.Length = 0)
        return

    for i, part in parts {
        SendSnippet(part, mode, useTempClipboard, false, false)   ; lösenord m.m. sparas inte i historiken

        if abortScript
            return

        Sleep 100
        SendEvent(i < parts.Length ? "{Tab}" : "{Enter}")
        Sleep 100
    }
}

;==================================================
; Autotype / delay
;==================================================
NormalizeAutotypeDelay(value, fallback := 45) {
    raw := Trim(value)

    if (raw = "")
        return fallback

    raw := RegExReplace(raw, "[^\d]")
    if (raw = "")
        return fallback

    ms := raw + 0

    if (ms < 0)
        ms := 0
    else if (ms > 1000)
        ms := 1000

    return ms
}

AutotypeDelayChanged(ctrl, *) {
    global AutotypeCharDelay

    raw := Trim(ctrl.Value)
    if (raw = "")
        return
    if !RegExMatch(raw, "^\d+$")
        return

    AutotypeCharDelay := NormalizeAutotypeDelay(raw, AutotypeCharDelay)
}

AutotypeDelayCommit(ctrl, *) {
    global AutotypeCharDelay

    value := NormalizeAutotypeDelay(ctrl.Value, AutotypeCharDelay)
    AutotypeCharDelay := value
    ctrl.Value := value
}

GetTypingDelay() {
    global AutotypeCharDelay
    return NormalizeAutotypeDelay(AutotypeCharDelay, 45)
}

NormalizeDelayClickMs(value, fallback := 300) {
    raw := Trim(value)

    if (raw = "")
        return fallback

    raw := RegExReplace(raw, "[^\d]")
    if (raw = "")
        return fallback

    ms := raw + 0

    if (ms < 0)
        ms := 0
    else if (ms > 10000)
        ms := 10000

    return ms
}

NormalDelayClickChanged(state, *) {
    global gNormalDelayClick
    gNormalDelayClick := state ? true : false
}

NormalDelayClickMsChanged(ctrl, *) {
    global gNormalDelayClickMs

    raw := Trim(ctrl.Value)
    if (raw = "")
        return
    if !RegExMatch(raw, "^\d+$")
        return

    gNormalDelayClickMs := NormalizeDelayClickMs(raw, gNormalDelayClickMs)
}

NormalDelayClickMsCommit(ctrl, *) {
    global gNormalDelayClickMs

    value := NormalizeDelayClickMs(ctrl.Value, gNormalDelayClickMs)
    gNormalDelayClickMs := value
    ctrl.Value := value
}

DoNormalDelayClick() {
    global gNormalDelayClick, gNormalDelayClickMs, abortScript

    if !gNormalDelayClick
        return true

    delayMs := NormalizeDelayClickMs(gNormalDelayClickMs, 300)

    if (delayMs > 0)
        Sleep delayMs

    if abortScript
        return false

    Click "Left"
    Sleep 80
    return true
}

SendChar_Autotype(ch) {
    if (ch = "`r")
        return

    if (ch = "`n")
        SendEvent("{Enter}")
    else if (ch = "`t")
        SendEvent("{Tab}")
    else
        SendEvent("{Text}" ch)
}

SendChar_Raw(ch) {
    if (ch = "`r")
        return

    if (ch = "`n")
        SendEvent("{Enter}")
    else if (ch = "`t")
        SendEvent("{Tab}")
    else
        SendEvent("{Raw}" ch)
}

SendChar_ASCII(ch) {
    code := Ord(ch)

    if (ch = "`r")
        return

    if (ch = "`n") {
        SendEvent("{Enter}")
        return
    }

    if (ch = "`t") {
        SendEvent("{Tab}")
        return
    }

    if (code >= 1 && code <= 127)
        SendEvent("{ASC " code "}")
    else if (code >= 160 && code <= 255)
        SendEvent("{ASC 0" code "}")      ; inledande 0 = ANSI (annars OEM -> fel tecken för å/ä/ö)
    else
        SendEvent("{Text}" ch)
}

IsOwnWindow(hwnd) {
    try return (WinGetPID("ahk_id " hwnd) = ProcessExist())
    catch
        return false
}

CaptureTargetWindow() {
    global gTargetWinHwnd, gUseStoredTarget

    gUseStoredTarget := false

    hwnd := 0
    try hwnd := WinExist("A")

    if (!hwnd || IsOwnWindow(hwnd))
        return gTargetWinHwnd

    gTargetWinHwnd := hwnd
    return hwnd
}

GetPreferredTargetWindow() {
    global gTargetWinHwnd, gUseStoredTarget

    storedOk := (gTargetWinHwnd && WinExist("ahk_id " gTargetWinHwnd)) ? true : false

    ; När något skickas från GUI:t ska det alltid gå till fönstret som var aktivt när GUI:t öppnades
    if (gUseStoredTarget && storedOk)
        return gTargetWinHwnd

    hwnd := 0
    try hwnd := WinExist("A")

    if (hwnd && !IsOwnWindow(hwnd))
        return hwnd

    return storedOk ? gTargetWinHwnd : 0
}

EnsureTargetWindowActive(waitSeconds := 0.8) {
    global gTargetWinHwnd

    hwnd := GetPreferredTargetWindow()
    if !hwnd
        return false

    gTargetWinHwnd := hwnd

    try WinActivate("ahk_id " hwnd)
    try WinWaitActive("ahk_id " hwnd, , waitSeconds)
    Sleep 120
    return true
}

WaitForModifiersReleased() {
    KeyWait "Ctrl", "T5"
    KeyWait "Alt", "T5"
    KeyWait "Shift", "T5"
    KeyWait "LWin", "T5"
    KeyWait "RWin", "T5"
}

LoadKeyboardLayoutHandle(layoutHex) {
    return DllCall("user32\LoadKeyboardLayoutW", "str", layoutHex, "uint", 1, "ptr")
}

SwitchTargetKeyboardLayout(layout) {
    global gTargetWinHwnd

    hwnd := GetPreferredTargetWindow()
    if !hwnd {
        ShowMsg "Hittar inget målfönster att byta tangentbordslayout på."
        return
    }

    switch StrLower(layout) {
        case "sv":
            layoutHex := "0000041D"
        case "en":
            layoutHex := "00000409"
        default:
            ShowMsg "Okänd layout: " layout
            return
    }

    hkl := LoadKeyboardLayoutHandle(layoutHex)
    if !hkl {
        ShowMsg "Kunde inte ladda tangentbordslayout " layoutHex
        return
    }

    gTargetWinHwnd := hwnd

    try WinActivate("ahk_id " hwnd)
    Sleep 80
    try DllCall("user32\PostMessageW", "ptr", hwnd, "uint", 0x0050, "ptr", 0, "ptr", hkl)
    try DllCall("user32\ActivateKeyboardLayout", "ptr", hkl, "uint", 0, "ptr")
    Sleep 120
}

KeyboardLayoutButtonClicked(layout, btn := "", info := "") {
    SwitchTargetKeyboardLayout(layout)
}

; Skriver texten tecken för tecken med vald teckenfunktion. Ctrl+Esc avbryter.
SendDirectChars(text, sendCharFn) {
    global abortScript
    abortScript := false

    if (text = "") {
        ShowMsg "Texten är tom!"
        return
    }

    charDelay := GetTypingDelay()

    WaitForModifiersReleased()
    EnsureTargetWindowActive()
    Sleep 250

    oldMode := A_SendMode
    SendMode "Event"

    try {
        Loop Parse, text {
            if abortScript
                break

            sendCharFn(A_LoopField)
            Sleep charDelay
        }
    } finally {
        SendMode oldMode
    }
}

SendDirect_Raw(text) {
    SendDirectChars(text, SendChar_Raw)
}

SendDirect_Autotype(text) {
    SendDirectChars(text, SendChar_Autotype)
}

SendDirect_ASCII(text) {
    SendDirectChars(text, SendChar_ASCII)
}

;==================================================
; RDPCLIP
;==================================================
GetRdpClipPath() {
    if (A_Is64bitOS && A_PtrSize = 4 && FileExist(A_WinDir "\SysNative\rdpclip.exe"))
        return A_WinDir "\SysNative\rdpclip.exe"

    return A_WinDir "\System32\rdpclip.exe"
}

IsRdpClipRunning() {
    return ProcessExist("rdpclip.exe") ? true : false
}

RdpClipStatusText() {
    return IsRdpClipRunning() ? "rdpclip: aktiv" : "rdpclip: stoppad"
}

UpdateRdpClipStatus() {
    global gRdpStatusCtrl
    if IsObject(gRdpStatusCtrl)
        gRdpStatusCtrl.Text := RdpClipStatusText()
}

StartRdpClip() {
    try {
        if !IsRdpClipRunning() {
            Run('"' GetRdpClipPath() '"')
            ProcessWait("rdpclip.exe", 2)
        }
    } catch {
        ShowMsg "Kunde inte starta rdpclip.exe"
    }

    UpdateRdpClipStatus()
}

StopRdpClip() {
    try {
        if IsRdpClipRunning() {
            ProcessClose("rdpclip.exe")
            ProcessWaitClose("rdpclip.exe", 2)
        }
    } catch {
        ShowMsg "Kunde inte stoppa rdpclip.exe"
    }

    UpdateRdpClipStatus()
}

RestartRdpClip() {
    try {
        if IsRdpClipRunning() {
            ProcessClose("rdpclip.exe")
            ProcessWaitClose("rdpclip.exe", 2)
            Sleep 300
        }

        Run('"' GetRdpClipPath() '"')
        ProcessWait("rdpclip.exe", 2)
    } catch {
        ShowMsg "Kunde inte starta om rdpclip.exe"
    }

    UpdateRdpClipStatus()
}

RdpClipButtonClicked(action, btn, info) {
    switch action {
        case "start":
            StartRdpClip()
        case "stop":
            StopRdpClip()
        case "restart":
            RestartRdpClip()
    }
}

;==================================================
; Hjälp
;==================================================
GetScriptHelpText() {
    return "
(
SNIPPETVERKTYG - HJÄLP

ÖVERSIKT
Det här skriptet samlar snippets, urklipp, urklippshistorik, kö och kommandoskapare i samma verktyg.
Du kan välja källa, se förhandsvisning, köra direkt mot aktivt målfönster och återgå till GUI:t om du vill behålla det öppet.

HUVUDFÖNSTRET
- Sök:
  Filtrerar snippets, urklippshistorik och kö samtidigt. Krysset i sökrutan rensar.
- Använd urklipp:
  Sätter nuvarande Windows-urklipp som aktiv källa.
- Behåll öppet:
  Döljer GUI:t under körning och visar det igen efteråt.
- Skrivfördröjning:
  Fördröjning per tecken för lägena Skriv / ASCII / Råtext där det används.
- Klick före inklistring:
  Valfri vänsterklick före vanlig inklistring (fördröjning i ms i rutan bredvid).
- ?:
  Öppnar den här hjälpen.
- Raden längst ner visar aktiv källa och vad den primära knappen gör.
- Fönstret går att dra större/mindre i kanterna. Storleken sparas per dator.

TANGENTBORD I HUVUDFÖNSTRET
- Pil upp / ner i sökrutan flyttar markeringen i den aktiva listan.
- Enter = primär åtgärd (Klistra in / Infoga / Kör kö).
- Ctrl+Enter = Skriv. Shift+Enter = lägg i / ta ur kö. Ctrl+L = login.
- När du söker markeras första träffen direkt, så sökord + Enter räcker.
- Ctrl+Tab / Ctrl+Shift+Tab = nästa / föregående flik.
- Esc = stäng fönstret.

KÄLLOR
- Urklipp:
  Det som ligger i Windows urklipp just nu.
- Snippet:
  Text från snippetfilerna/flikarna.
- Historikpost:
  Sparade poster från skriptets egen urklippshistorik.
- Kö:
  Flera textposter som körs i följd.

SKICKLÄGEN
- Klistra in / Infoga:
  Klistrar in text eller återställer hela clipboard-posten.
- Skriv:
  Skriver tecken för tecken via SendEvent + {Text}.
- ASCII:
  Skickar ASCII-koder där det går.
- Råtext:
  Skickar text tecken för tecken utan specialtolkning.

SNIPPETS OCH FLIKAR
- Flikar läses från filerna i Snippets-mappen. Fliklistan sparas i Snippets\tabs.txt och överlever därför uppdateringar av scriptet.
- ## skapar en vanlig snippet eller huvudrubrik.
- ### under en ##-rubrik skapar grupperade undersnippets.
- Knappen "Redigera" (eller Ctrl+Alt+E) öppnar snippet-redigeraren:
  - skapa, byt namn på, flytta och ta bort flikar
  - skapa grupper, snippets, duplicera, flytta upp/ner och sortera A-Ö
  - flytta en snippet till annan grupp via rullistan Grupp
  - infoga variabler med knappar (ingen kod behövs)
  - listan "Variabler i snippeten" visar vad texten innehåller - dubbelklicka på
    en rad för att ändra t.ex. alternativen i en rullista
  - sökrutan ovanför listan (Ctrl+F) söker på titel och text i alla flikar
  - Testa snippet visar resultatet utan att skicka något
  - Spara allt (Ctrl+S) tar säkerhetskopia i Snippets\backup
- Högerklick på en flik öppnar meny för att:
  - redigera snippets i redigeraren
  - redigera snippetfilen som text
  - öppna snippetmappen
  - ladda om snippets

TANGENTER I SNIPPETS
- {Tab} och {Enter} i en snippet skickas som tangenttryck i alla skicklägen.
- Exempel login:   {{användare}}{Tab}{{lösenord}}{Enter}
- Exempel kommando som körs direkt:   ipconfig /all{Enter}
- Skriv tangenten på samma rad som texten (en radbrytning skickas också).
- Gäller snippets, kön och kommando-skaparen - inte urklipp och historik.

GLOBALA VARIABLER
- {{@namn}} fylls i automatiskt och frågas aldrig om.
- Egna globala variabler hanteras under "Globala variabler..." i redigeraren.
- Inbyggda: {{@datum}}, {{@datum:yyyy-MM-dd}} m.fl. format.

VARIABELMINNE
- Textfält och rullistor kommer ihåg de 5 senaste värdena per variabelnamn.
- Välj ett tidigare värde i rullistan i variabelrutan.
- Variabler med namn som liknar lösenord/token/nyckel sparas aldrig.
- Minnet ligger i Snippets\variable_memory.txt.

VARIABLER I SNIPPETS
Vanlig textvariabel:
- {{namn}}
  Visas som ett vanligt textfält.
- {{server_namn|default=SRV01}}
  Vanligt textfält med defaultvärde.

Dropdown:
- {{miljö|dropdown:Prod, Test, Dev}}
- {{site|dropdown:Stockholm, Göteborg, Malmö|default=Göteborg}}

Radioknappar:
- {{prio|radio:P1, P2, P3}}
- {{ja_nej|radio:Ja, Nej|default=Ja}}

Övriga snippetblock:
- [[val1, val2, val3]]
  Kryssruta-grupp där valen returneras i den ordning du klickar dem.
- [[REPEAT]] ... [[/REPEAT]]
  Ett block som kan upprepas flera gånger.
  Repeat-rader stödjer också vanliga textfält, dropdown och radioknappar.

KÖ
- Lägg i kö:
  Lägger vald snippet, texthistorikpost eller bildhistorikpost i kön.
- Kopiera:
  Lägger hela kön (text + bilder) i urklipp som ett meddelande.
- Ta bort ur kö / Ta bort från kö:
  Tar bort vald post från kön.
- Töm kö:
  Rensar hela kön.
- Flytta upp / Flytta ner:
  Fungerar för köposter.
- Töm kö efter körning:
  Rensar kön automatiskt efter körning om rutan är ikryssad.

LOGIN
- Knappen "Login" (eller Ctrl+L i huvudfönstret) skickar användarnamn, Tab, lösenord, Enter.
- Finns det poster i kön används de, en i taget med Tab emellan och Enter efter sista.
- Är kön tom används de två senaste ej fästa textposterna i urklippshistoriken
  (kopiera användarnamn först, sedan lösenord) - samma som Ctrl+Alt+I.
- Knappen öppnar en meny där du väljer skickläge. Ctrl+L kör direkt som Råtext.
- Det som skickas via Login sparas inte i historiken.

URKLIPPSHISTORIK
- Nya urklipp sparas automatiskt.
- Hela clipboard-posten sparas via ClipboardAll.
- Text, bilder, filer/mappar och andra icke-textformat kan sparas.
- Bildposter försöker få en separat previewbild.
- Filer/mappar sparas med bättre textpreview:
  - kort sammanfattning i listan
  - full sökvägslista i förhandsvisningen
- Fäst post håller posten kvar överst.
- Flytta upp / Flytta ner fungerar även för fästa historikposter.
- Text- och bildposter kan läggas i kö (filer/annat kan inte).
- Icke-text kan återställas med Klistra in men inte köras som Råtext/ASCII/Skriv.

FILTER I URKLIPPSHISTORIKEN
- Knapparna ovanför listan: Alla, Text, Bilder, Filer, Annat.
- Bilder visar både kopierade bilder och kopierade bildfiler (.png, .jpg ...).
- Filändelser hittas automatiskt i kopierade filer och får egna knappar
  (de vanligaste visas, resten under "Fler ▾").
- Klicka på ett valt filter igen för att gå tillbaka till Alla.
- Filtret fungerar tillsammans med sökrutan.

TEXT OCH BILDER I SAMMA MEDDELANDE
- Lägg text och bilder i kön i den ordning de ska komma (Ctrl+klick eller "Lägg i kö").
- "Kopiera" vid kön lägger allt i urklipp som ett meddelande - klistra in med Ctrl+V.
- "Klistra in" med kön som källa klistrar in allt direkt i målfönstret.
- Fungerar i program som tar emot formaterad text (Teams, Outlook, Word, webbläsare).
  Program som bara tar vanlig text får bara texten.
- Kö med bilder kan inte köras som Skriv/ASCII/Råtext eller login.

FÖRHANDSVISNING
- Textposter visas i preview-rutan.
- Bildposter visas som bild när previewbild finns.
- Fil/mappposter visar full lista med sökvägar i preview-rutan.
- Preview följer aktiv källa: urklipp, snippet, historik eller kö.

LISTBETEENDE
- Dubbelklick på textsnippet = kör Råtext direkt.
- Dubbelklick på texthistorik = kör vald historikpost direkt.
- Dubbelklick på bild/filer/binary i historiken = återställ och klistra in.
- Ctrl+klick på snippet, text- eller bildpost i historiken = lägg till / ta bort i kö.

KOMMANDO-SKAPARE
- Öppnas med Ctrl+Alt+J.
- Du kan skriva eller klistra in egen text/kommandon.
- Samma variabelsyntax fungerar här också:
  - textfält
  - dropdown
  - radioknappar
  - checkboxgrupper
  - repeat-block
- Texten kan köras i alla skicklägen.
- Har egen "Behåll öppet"-ruta.

MÅLFÖNSTER OCH SKICKNING
- Skriptet försöker minnas och återaktivera senaste målfönstret.
- Modifieringstangenter väntas ut före skickning.
- SV / EN-knapparna försöker byta tangentbordslayout i målfönstret.
- Ctrl+Esc sätter abortflagga för pågående skickning.

RDPCLIP
- Visar status för rdpclip.exe längst ner till höger.
- Ikonknapparna bredvid: Starta, Stoppa och Starta om rdpclip.exe.
- Praktiskt när clipboard i RDP beter sig konstigt.

SNABBKOMMANDON
- Ctrl+Alt+Space = öppna huvudfönstret
- Ctrl+Alt+Shift+Space = öppna och centrera fönstren på skärmen där muspekaren är
  (räddar fönster som hamnat utanför skärmen efter skärmbyte)
- Ctrl+Alt+R = ladda om snippets och historik
- Ctrl+Alt+Q = ladda om hela scriptet
- Ctrl+Alt+J = öppna Kommando-skapare
- Ctrl+Alt+E = öppna snippet-redigeraren
- Ctrl+Alt+I = kör login-sekvens med de 2 senaste ej fästa textposterna
- Ctrl+Alt+O = kör senaste ej fästa textposten och skicka Enter
- Ctrl+Alt+V / T / A / G = använd senaste posten från egen historik
  - V = normal
  - T = råtext
  - A = ASCII
  - G = råtext
- Ctrl+Win+V / T / A / G = använd nuvarande Windows-urklipp
  - V = normal
  - T = autotype
  - A = ASCII
  - G = råtext
- Shift+Alt+1..9 = kör historikpost 1..9 som råtext
- Ctrl+Esc = avbryt pågående skickning

LAGRING
- Snippets lagras i Snippets-mappen bredvid scriptet.
- Flikar och senast använda inställningar sparas i själva scriptet, så de följer
  med när du kopierar scriptet till en annan dator. Fönsterpositioner ligger i
  Snippets\window.ini eftersom de hör till datorn.
- Urklippshistoriken lagras i Snippets\clipboard_history.
- Historik rensas efter inställd retentiontid om posten inte är fäst.
- ScriptEditor styr vilket program som används när snippetfiler öppnas.

TIPS
- Använd grupper med ### när en huvudrubrik ska ha flera undersnippets.
- Använd dropdown/radio när du vill styra inmatning och undvika stavfel.
- Använd repeat-block när samma radtyp ska fyllas i flera gånger.
- Lägg ofta använda textposter i kö och kör dem tillsammans.
)"
}

ShowHelpDialog(btn := "", info := "") {
    global guiHelp, gHelpEdit, UiFont

    if IsObject(guiHelp) {
        try guiHelp.Show()
        try WinActivate("ahk_id " guiHelp.Hwnd)
        return
    }

    InitOwnerDrawButtons()
    theme := GetCachedTheme()

    winW := 780
    winH := 740
    margin := 16

    guiHelp := Gui("+AlwaysOnTop -Resize", "Hjälp")
    guiHelp.MarginX := margin
    guiHelp.MarginY := margin
    guiHelp.BackColor := theme.Bg

    guiHelp.SetFont("s14 w600 c" theme.Fg, UiFont)
    guiHelp.Add("Text", "xm y14 w" (winW - margin * 2) " h30 0x200 c" theme.Fg " BackgroundTrans", "Så fungerar snippetverktyget")
    guiHelp.SetFont("s10 w400", UiFont)

    gHelpEdit := guiHelp.Add("Edit"
        , "xm y54 w" (winW - margin * 2) " h" (winH - 54 - 62) " Multi ReadOnly VScroll -E0x200"
        , GetScriptHelpText())
    ApplyEditTheme(gHelpEdit, theme, theme.ListBg, theme.Fg)

    AddDarkButton(guiHelp, "x" (winW - margin - 100) " y" (winH - 46) " w100 h30", "Stäng", theme, HelpDialogClosed, "accent")

    guiHelp.OnEvent("Close", HelpDialogClosed)
    guiHelp.OnEvent("Escape", HelpDialogClosed)

    guiHelp.Show("w" winW " h" winH)
    ApplyWindowTheme(guiHelp, theme)
}

HelpDialogClosed(*) {
    global guiHelp, gHelpEdit

    if IsObject(guiHelp)
        try guiHelp.Destroy()

    guiHelp := 0
    gHelpEdit := 0
}

;==================================================
; Flik-hantering / editor
;==================================================
OpenInEditor(filePath) {
    global ScriptEditor

    if !FileExist(filePath) {
        ShowMsg "Filen finns inte:`n" filePath
        return
    }

    try {
        if (ScriptEditor != "")
            Run('"' ScriptEditor '" "' filePath '"')
        else
            Run('notepad.exe "' filePath '"')
    } catch {
        try Run('notepad.exe "' filePath '"')
        catch
            ShowMsg "Kunde inte öppna filen:`n" filePath
    }
}

OpenCurrentTabSnippetFile(tabIdx) {
    global SnipTabs

    if (tabIdx < 1 || tabIdx > SnipTabs.Length) {
        ShowMsg "Ogiltig flik."
        return
    }

    OpenInEditor(SnipTabs[tabIdx].File)
}

OpenSnippetsFolder() {
    global SnipDir

    if !InStr(FileExist(SnipDir), "D")
        DirCreate(SnipDir)

    Run('explorer.exe "' SnipDir '"')
}

FindTabIndexByHwnd(hwnd) {
    global gTabButtons

    if !IsSet(gTabButtons)
        return 0

    for _, entry in gTabButtons {
        if (entry.Btn.Hwnd = hwnd)
            return entry.Idx
    }

    return 0
}

; Sant om kontrollen ar en av flikknapparna i huvudfonsraden.
; Anvands for att saga till layouten att flikarna aldrig ska flyta med hogerkanten,
; utan halla ihop raden nar fonstret andrar storlek.
IsMainTabButton(hwnd) {
    global gTabButtons

    if !IsSet(gTabButtons)
        return false

    for _, entry in gTabButtons {
        try {
            if (entry.Btn.Hwnd = hwnd)
                return true
        }
    }

    return false
}

ShowTabContextMenu(tabIdx) {
    global gTabContextMenu, gContextTabIdx, SnipTabs

    if (tabIdx < 1 || tabIdx > SnipTabs.Length)
        return

    gContextTabIdx := tabIdx

    m := Menu()
    m.Add("Öppna snippet-redigeraren", TabMenuEditTabsClicked)
    m.Default := "Öppna snippet-redigeraren"
    m.Add()
    m.Add("Redigera snippetfil som text", TabMenuEditSnippetFileClicked)
    m.Add("Öppna snippetmappen", TabMenuOpenFolderClicked)
    m.Add("Välj mapp för fliken...", TabMenuPickFolderClicked)
    m.Add("Ladda om snippets", TabMenuReloadClicked)
    m.Add()
    m.Add("Ny delad flik...", TabMenuNewSharedClicked)

    gTabContextMenu := m

    m.Show()
}

TabMenuEditSnippetFileClicked(*) {
    global gContextTabIdx
    OpenCurrentTabSnippetFile(gContextTabIdx)
}

TabMenuOpenFolderClicked(*) {
    OpenSnippetsFolder()
}

TabMenuEditTabsClicked(*) {
    global gContextTabIdx
    ShowSnippetEditor(gContextTabIdx)
}

TabMenuPickFolderClicked(*) {
    global gContextTabIdx

    chosen := DirSelect("Välj mapp där fliken ska ligga:", 3)
    if (chosen = "")
        return

    PointTabToFolder(gContextTabIdx, chosen)
}

TabMenuNewSharedClicked(*) {
    global SnipTabs

    ib := InputBox("Namn på den nya delade fliken:", "Ny delad flik", "w400 h130")
    if (ib.Result != "OK")
        return

    name := Trim(ib.Value)
    if (name = "")
        return

    for _, t in SnipTabs {
        if (StrCompare(t.Title, name, false) = 0) {
            ShowMsg("Det finns redan en flik som heter `" name `".", "Ny delad flik", "Icon!")
            return
        }
    }

    chosen := DirSelect("Välj mapp där den delade fliken ska ligga:", 3)
    if (chosen = "")
        return

    SnipTabs.Push({Title: name, File: "", Items: []})
    PointTabToFolder(SnipTabs.Length, chosen)
}

; Pekar om en flik till valfri mapp: snippetfilen får flikens namn
; (t.ex. \\server\delat\Delat.txt) och skapas vid behov.
PointTabToFolder(tabIdx, folder) {
    global SnipTabs

    if (tabIdx < 1 || tabIdx > SnipTabs.Length)
        return false

    folder := RTrim(folder, "\/")
    if (folder = "")
        return false

    SnipTabs[tabIdx].File := folder "\" MakeSafeFileName(SnipTabs[tabIdx].Title) ".txt"

    if !SaveTabsConfig(SnipTabs) {
        ShowMsg("Kunde inte spara Snippets\tabs.txt.", "Fliken", "Icon!")
        return false
    }

    EnsureStorage()
    ApplyTabsChanged()
    return true
}

; Laddar om snippets och bygger om huvudfönstret efter flikändring.
ApplyTabsChanged() {
    global guiSnip, gSelectedTab

    LoadAllSnips()

    if (gSelectedTab > SnipTabs.Length || gSelectedTab < 1)
        gSelectedTab := 1

    if IsObject(guiSnip) {
        if MainGuiVisible() {
            BuildMainGui(gSelectedTab)
        } else {
            DestroyMainGui()
            SetTimer(PrebuildMainGui, -200)
        }
    }
}

OpenCommandCreatorClicked(*) {
    OpenCommandCreatorHotkey()
}

OpenSnippetEditorClicked(btn := "", info := "") {
    global gSelectedTab
    ShowSnippetEditor(gSelectedTab)
}

TabMenuReloadClicked(*) {
    ReloadAllSnips()
}

WM_CONTEXTMENU_TABS(wParam, lParam, msg, hwnd) {
    tabIdx := FindTabIndexByHwnd(wParam)
    if !tabIdx
        return

    ShowTabContextMenu(tabIdx)
    return 0
}

;==================================================
; Fönsterposition (sparas i Snippets\window.ini)
;==================================================
GetWindowIniPath() {
    global SnipDir
    return SnipDir "\window.ini"
}

; Sparar övre vänstra hörnet. Hoppar över minimerade fönster (-32000).
SaveGuiPosition(guiObj, section) {
    if !IsObject(guiObj)
        return

    try {
        WinGetPos(&x, &y, , , "ahk_id " guiObj.Hwnd)
        if (x <= -30000 || y <= -30000)
            return

        ; maximerat fönster: behåll den senast sparade normala positionen/storleken
        if (WinGetMinMax(guiObj.Hwnd) != 0)
            return

        ini := GetWindowIniPath()
        IniWrite(x, ini, section, "X")
        IniWrite(y, ini, section, "Y")

        if (section = "Main") {
            guiObj.GetClientPos(, , &cw, &ch)
            if (cw >= 400 && ch >= 300) {
                IniWrite(cw, ini, section, "W")
                IniWrite(ch, ini, section, "H")
            }
        }
    }
}

; Returnerar "x" X " y" Y om en sparad position finns och fortfarande ligger
; på en befintlig skärm (t.ex. efter att en monitor kopplats bort), annars "".
GetSavedGuiPosOpts(section, winW, winH) {
    ini := GetWindowIniPath()

    x := IniRead(ini, section, "X", "")
    y := IniRead(ini, section, "Y", "")

    if !RegExMatch(x, "^-?\d+$") || !RegExMatch(y, "^-?\d+$")
        return ""

    x += 0
    y += 0

    Loop MonitorGetCount() {
        MonitorGetWorkArea(A_Index, &l, &t, &r, &b)

        ; Titelraden (en bit av fönstrets överkant) måste vara synlig på skärmen
        if (x + 100 < r && x + winW - 100 > l && y >= t - 10 && y + 40 < b)
            return "x" x " y" y
    }

    return ""
}

SaveAllGuiPositions(*) {
    global guiSnip, guiCmdCreator, gEd
    SaveGuiPosition(guiSnip, "Main")
    SaveGuiPosition(guiCmdCreator, "CmdCreator")
    if IsObject(gEd)
        SaveGuiPosition(gEd.Gui, "Editor")
}

;==================================================
; Avslut / omladdning
;==================================================
; När scriptet avslutas (eller laddas om med Ctrl+Alt+Q) frigör AutoHotkey de globala
; variablerna INNAN fönstren förstörs. Fönstren skickar då fortfarande WM_NOTIFY,
; WM_DRAWITEM och WM_CTLCOLOR till hanterarna, som läser globala Map-objekt som inte
; längre finns -> "This global variable has not been assigned a value".
; Därför avregistreras hanterarna och alla fönster förstörs här, medan allt fortfarande lever.
OnScriptExit(*) {
    global gBrushCache

    try SaveAllGuiPositions()
    try SaveSettings()
    try OnClipboardChange(ClipboardChanged, 0)

    for msgId in [0x0133, 0x0134, 0x0135, 0x0138]
        try OnMessage(msgId, WM_CTLCOLOR_DARK, 0)

    try OnMessage(0x004E, WM_NOTIFY_DARK_HEADERS, 0)
    try OnMessage(0x002B, WM_DRAWITEM, 0)
    try OnMessage(0x0200, WM_MOUSEMOVE_BTN, 0)
    try OnMessage(0x02A3, WM_MOUSELEAVE_BTN, 0)
    try OnMessage(0x007B, WM_CONTEXTMENU_TABS, 0)

    DetectHiddenWindows true

    try {
        for hwnd in WinGetList("ahk_class AutoHotkeyGUI ahk_pid " ProcessExist()) {
            try {
                g := GuiFromHwnd(hwnd)
                if IsObject(g)
                    g.Destroy()
            }
        }
    }

    try {
        for _, hBrush in gBrushCache
            DllCall("gdi32\DeleteObject", "ptr", hBrush)
        gBrushCache := Map()
    }
}

;==================================================
; GUI - huvudfönster
;==================================================
DestroyMainGui() {
    global guiSnip, gRdpStatusCtrl, gHistoryLv, gSelectedHistoryRow, gHistoryPinBtn, gSearchEdit
    global gSnipLv, gSelectedSnippetRow, gSnippetHeaderCtrl, gPreviewEdit, gPreviewPic, gPreviewSource, gPreviewBox
    global gQueueLv, gSelectedQueueRow, gQueueHeaderCtrl, gQueueClearAfterRunChk
    global gKeepGuiOpenChk, gActiveSourceCtrl, gCommonQueueToggleBtn, gAutotypeDelayEdit
    global gNormalDelayClickChk, gNormalDelayClickEdit, gTabButtons, gLoginModeChk
    global gRunNormalBtn, gRunAutotypeBtn, gRunAsciiBtn, gRunRawBtn
    global gMoveUpBtn, gMoveDownBtn, gClearQueueBtn
    global gHistChips, gHistExtSlots, gHistMoreBtn, gHistChipHwnds, gCopyQueueBtn

    SaveGuiPosition(guiSnip, "Main")

    UnregisterListViewHeaderTheme(gSnipLv)
    UnregisterListViewHeaderTheme(gHistoryLv)
    UnregisterListViewHeaderTheme(gQueueLv)

    if IsObject(guiSnip)
        try guiSnip.Destroy()

    guiSnip := 0
    gRdpStatusCtrl := 0
    gHistoryLv := 0
    gSelectedHistoryRow := 0
    gHistoryPinBtn := 0
    gSearchEdit := 0
    gSnipLv := 0
    gSelectedSnippetRow := 0
    gSnippetHeaderCtrl := 0
    gPreviewEdit := 0
    gPreviewPic := 0
    gPreviewBox := 0
    gPreviewSource := ""
    gQueueLv := 0
    gSelectedQueueRow := 0
    gQueueHeaderCtrl := 0
    gQueueClearAfterRunChk := 0
    gKeepGuiOpenChk := 0
    gActiveSourceCtrl := 0
    gCommonQueueToggleBtn := 0
    gAutotypeDelayEdit := 0
    gNormalDelayClickChk := 0
    gNormalDelayClickEdit := 0
    gTabButtons := []
    gLoginModeChk := 0
    gRunNormalBtn := 0
    gRunAutotypeBtn := 0
    gRunAsciiBtn := 0
    gRunRawBtn := 0
    gMoveUpBtn := 0
    gMoveDownBtn := 0
    gClearQueueBtn := 0
    gCopyQueueBtn := 0
    gHistChips := []
    gHistExtSlots := []
    gHistMoreBtn := 0
    gHistChipHwnds := Map()
}

GuiClosed(*) {
    HideMainGui()
    return true   ; hindrar att fönstret förstörs - det göms och återanvänds
}

MainGuiEscape(*) {
    HideMainGui()
}

MainGuiVisible() {
    global guiSnip
    if !IsObject(guiSnip)
        return false
    try return DllCall("user32\IsWindowVisible", "ptr", guiSnip.Hwnd, "int") ? true : false
    catch
        return false
}

HideMainGui() {
    global guiSnip
    if !IsObject(guiSnip)
        return
    SaveGuiPosition(guiSnip, "Main")
    try guiSnip.Hide()
}

; Visar huvudfönstret igen efter att en variabeldialog avbrutits
ReshowMainGui(wasVisible := true) {
    global guiSnip

    if (!wasVisible || !IsObject(guiSnip))
        return

    try guiSnip.Show()
    SetTimer(ActivateAndFocusMainGui.Bind(guiSnip.Hwnd), -10)
}

ShowMainGui() {
    global guiSnip, MainW, MainH
    if !IsObject(guiSnip)
        return
    ; Storleken rörs inte här - fönstret behåller den storlek det hade när det gömdes
    try {
        if (WinGetMinMax(guiSnip.Hwnd) = 1)
            guiSnip.Show()
        else
            guiSnip.Show(GetSavedGuiPosOpts("Main", MainW, MainH))
    } catch {
        try guiSnip.Show()
    }
}

; Bygger fönstret osynligt i förväg så att första öppningen också går direkt
PrebuildMainGui() {
    global SnipTabs, guiSnip, gSelectedTab

    if IsObject(guiSnip) || SnipTabs.Length = 0
        return

    tab := (gSelectedTab >= 1 && gSelectedTab <= SnipTabs.Length) ? gSelectedTab : 1
    BuildMainGui(tab, true)
}

TabButtonClicked(tabIdx, btn, info) {
    SwitchTab(tabIdx)
}

UpdateTabButtonAppearance(btnObj, title, isSelected, theme) {
    global gBtnMeta

    if !IsObject(btnObj)
        return

    if gBtnMeta.Has(btnObj.Hwnd) {
        gBtnMeta[btnObj.Hwnd].Label := title
        gBtnMeta[btnObj.Hwnd].Selected := isSelected ? true : false
    }

    DllCall("InvalidateRect", "ptr", btnObj.Hwnd, "ptr", 0, "int", true)
    DllCall("UpdateWindow", "ptr", btnObj.Hwnd)
}

SwitchTab(tabIdx) {
    global SnipTabs, gSelectedTab, gTabButtons

    if (tabIdx < 1 || tabIdx > SnipTabs.Length)
        return

    if (tabIdx = gSelectedTab) {
        FocusSearchEditAtEnd()
        return
    }

    gSelectedTab := tabIdx
    theme := GetCachedTheme()

    for _, entry in gTabButtons
        UpdateTabButtonAppearance(entry.Btn, entry.Title, entry.Idx = gSelectedTab, theme)

    RefreshSnippetList()
    FocusSearchEditAtEnd()
}

ShowSnippetMenu(selectedTab := 0) {
    global SnipTabs, guiSnip, gSelectedTab

    CaptureTargetWindow()

    if (SnipTabs.Length = 0) {
        ShowMsg "Inga flikar är definierade."
        return
    }

    if (selectedTab < 1 || selectedTab > SnipTabs.Length)
        selectedTab := gSelectedTab
    if (selectedTab < 1 || selectedTab > SnipTabs.Length)
        selectedTab := 1

    if IsObject(guiSnip) {
        wasVisible := MainGuiVisible()

        if (selectedTab != gSelectedTab)
            SwitchTab(selectedTab)

        RefreshHistoryList()
        RefreshQueueList()

        if !wasVisible {
            RefreshSnippetList()
            SetActiveSource("clipboard", false)
            ClearSharedPreview()
        }

        ; Visa fönstret först - urklippet läses in direkt efteråt
        ShowMainGui()
        SetTimer(ActivateAndFocusMainGui.Bind(guiSnip.Hwnd), -10)

        if !wasVisible
            SetTimer(DeferredClipboardPreview, -40)

        return
    }

    gSelectedTab := selectedTab
    BuildMainGui(selectedTab)
}

; Layout:
;   rad 1  sökruta | Använd urklipp ............ Redigera | Kommando | ?
;   rad 2  flikar (pill-knappar)
;   mitten Snippets | Urklippshistorik | Förhandsvisning + åtgärder + kö
;   botten inställningsrad (växlar, fördröjningar, tangentbord, rdpclip) + statusrad
BuildMainGui(selectedTab, prebuild := false) {
    global SnipTabs, guiSnip, gBtnMeta, gRdpStatusCtrl, gSelectedTab, gTabButtons, gTheme
    global gHistoryLv, gHistoryPinBtn, gSearchEdit, gSearchText, gPreviewEdit, gPreviewPic, gPreviewBox
    global gSnipLv, gSnippetHeaderCtrl, gQueueLv, gQueueHeaderCtrl, gQueueClearAfterRunChk, gQueueClearAfterRun
    global gKeepGuiOpen, gKeepGuiOpenChk, gActiveSourceCtrl, gCommonQueueToggleBtn
    global gLoginMode, gLoginModeChk
    global gRunNormalBtn, gRunAutotypeBtn, gRunAsciiBtn, gRunRawBtn
    global gMoveUpBtn, gMoveDownBtn, gClearQueueBtn
    global gAutotypeDelayEdit, AutotypeCharDelay
    global gNormalDelayClick, gNormalDelayClickChk, gNormalDelayClickMs, gNormalDelayClickEdit
    global MainW, MainH, UiFont, MonoFont, IconFont, gMainAnchors, gMainBase, gUpdateBannerBtn, gUpdateDismissBtn

    gSelectedTab := selectedTab

    DestroyMainGui()

    gMainAnchors := []
    gMainBase := 0
    gTabButtons := []
    InitOwnerDrawButtons()

    theme := GetThemeColors()
    gTheme := theme
    fg := theme.Fg
    dim := theme.FgDim
    mute := theme.FgMute

    winW := MainW
    winH := MainH
    M := 16
    gap := 8

    guiSnip := Gui("+AlwaysOnTop +Resize +MinSize" MainW "x600", "Snippetverktyg")
    guiSnip.MarginX := M
    guiSnip.MarginY := M
    guiSnip.BackColor := theme.Bg
    guiSnip.SetFont("s10 c" fg, UiFont)

    ; ---------- Rad 1: sök + globala knappar ----------
    sx := M
    sy := 14
    sw := 520
    sh := 36
    innerW := sw - 72

    guiSnip.SetFont("s11", IconFont)
    guiSnip.Add("Text", "x" sx " y" sy " w36 h" sh " Center 0x200 c" mute " Background" theme.EditBg, Chr(0xE721))
    guiSnip.SetFont("s10", UiFont)

    guiSnip.Add("Text", "x" (sx + 36) " y" sy " w" innerW " h7 Background" theme.EditBg, "")
    gSearchEdit := guiSnip.Add("Edit", "x" (sx + 36) " y" (sy + 7) " w" innerW " h22 -E0x200", gSearchText)
    guiSnip.Add("Text", "x" (sx + 36) " y" (sy + 29) " w" innerW " h7 Background" theme.EditBg, "")
    ApplyEditTheme(gSearchEdit, theme)
    try DllCall("user32\SendMessageW", "ptr", gSearchEdit.Hwnd, "uint", 0x1501, "ptr", 1, "wstr", "Sök i snippets, historik och kö")
    gSearchEdit.OnEvent("Change", SearchEditChanged)

    AddDarkButton(guiSnip, "x" (sx + sw - 36) " y" sy " w36 h" sh, "", theme, ClearSearchClicked, "icon", Chr(0xE711), theme.EditBg)

    AddDarkButton(guiSnip, "x" (sx + sw + gap) " y" sy " w156 h" sh, "Använd urklipp", theme, ClipboardActiveClicked, "std", Chr(0xE77F))

    helpX := winW - M - 36
    cmdX := helpX - gap - 126
    editX := cmdX - gap - 116
    AddDarkButton(guiSnip, "x" editX " y" sy " w116 h" sh, "Redigera", theme, OpenSnippetEditorClicked, "std", Chr(0xE70F))
    AddDarkButton(guiSnip, "x" cmdX " y" sy " w126 h" sh, "Kommando", theme, OpenCommandCreatorClicked, "std", Chr(0xE756))
    AddDarkButton(guiSnip, "x" helpX " y" sy " w36 h" sh, "", theme, ShowHelpDialog, "std", Chr(0xE897))

    ; ---------- Rad 2: flikar ----------
    tabsY := 60
    tabH := 30
    tabGap := 4
    widths := []
    total := 0

    for _, tab in SnipTabs {
        tw := Max(64, StrLen(tab.Title) * 8 + 30)
        widths.Push(tw)
        total += tw + tabGap
    }

    avail := winW - M * 2
    scale := (total > avail) ? (avail / total) : 1
    tabX := M

    for idx, tab in SnipTabs {
        tw := Floor(widths[idx] * scale)
        tabBtn := AddDarkButton(guiSnip, "x" tabX " y" tabsY " w" tw " h" tabH, tab.Title, theme, TabButtonClicked.Bind(idx), "tab")
        gBtnMeta[tabBtn.Hwnd].Selected := (idx = selectedTab)
        gTabButtons.Push({Btn: tabBtn, Idx: idx, Title: tab.Title})
        tabX += tw + tabGap
    }

    ; ---------- Uppdateringsknapp (visas bara när en ny release finns) + kryssknapp ----------
    updW := 196
    updX := winW - M - updW - tabH - 4
    gUpdateBannerBtn := AddDarkButton(guiSnip, "x" updX " y" tabsY " w" updW " h" tabH
        , "Uppdatering tillgänglig", theme, UpdateBannerClicked, "warn", Chr(0xE7BA))
    gUpdateBannerBtn.Visible := false
    guiSnip.SetFont("s12", IconFont)  ; ikonfont for krysset, aterstalls direkt efter
    gUpdateDismissBtn := guiSnip.Add("Text", "x" (updX + updW + 4) " y" tabsY " w" tabH " h" tabH " Center 0x200 Background" theme.Warn " c" theme.WarnFg, Chr(0xE711))
    guiSnip.SetFont("s10", UiFont)
    gUpdateDismissBtn.OnEvent("Click", (*) => UpdateBannerDismiss())
    gUpdateDismissBtn.Visible := false
    ShowUpdateBannerIfKnown()

    ; ---------- Mått för mittdelen ----------
    headY := 102
    headH := 22
    listY := 128

    barH := 36
    hintH := 22
    barY := winH - M - hintH - gap - barH
    hintY := winH - M - hintH + 4
    colBottom := barY - 14
    listH := colBottom - listY

    c1x := M
    c1w := 360
    c2x := c1x + c1w + 12
    c2w := 492
    c3x := c2x + c2w + 12
    c3w := winW - M - c3x

    ; ---------- Rubriker ----------
    guiSnip.SetFont("s10 w600", UiFont)
    gSnippetHeaderCtrl := guiSnip.Add("Text", "x" c1x " y" headY " w" c1w " h" headH " 0x200 c" fg " BackgroundTrans", "")
    guiSnip.Add("Text", "x" c2x " y" headY " w128 h" headH " 0x200 c" fg " BackgroundTrans", "Urklippshistorik")
    guiSnip.Add("Text", "x" c3x " y" headY " w" c3w " h" headH " 0x200 c" fg " BackgroundTrans", "Förhandsvisning")
    guiSnip.SetFont("s10 w400", UiFont)

    ; ---------- Kolumn 1: snippets ----------
    gSnipLv := guiSnip.Add("ListView", "x" c1x " y" listY " w" c1w " h" listH " -Multi -Hdr -E0x200 LV0x10000", ["Titel"])
    gSnipLv.OnEvent("ItemSelect", SnippetListSelect)
    gSnipLv.OnEvent("Click", SnippetListClick)
    gSnipLv.OnEvent("DoubleClick", SnippetListDoubleClick)
    ApplyListViewColors(gSnipLv, theme, 22)

    ; ---------- Kolumn 2: filterknappar + urklippshistorik ----------
    ; filterknapparna ligger i rubrikraden direkt efter texten "Urklippshistorik"
    histTitleW := 132
    BuildHistoryFilterChips(c2x + histTitleW, headY - 1, headH + 2, c2w - histTitleW, theme)
    gHistoryLv := guiSnip.Add("ListView", "x" c2x " y" listY " w" c2w " h" listH " -Multi -Hdr -E0x200 LV0x10000", ["★", "Dag", "Tid", "Innehåll"])
    gHistoryLv.OnEvent("ItemSelect", HistoryListSelect)
    gHistoryLv.OnEvent("Click", HistoryListClick)
    gHistoryLv.OnEvent("DoubleClick", HistoryListDoubleClick)
    ApplyListViewColors(gHistoryLv, theme, 22)

    ; ---------- Kolumn 3: förhandsvisning ----------
    previewH := 230
    guiSnip.SetFont("s10", MonoFont)
    gPreviewEdit := guiSnip.Add("Edit", "x" c3x " y" listY " w" c3w " h" previewH " Multi ReadOnly VScroll -E0x200", "")
    guiSnip.SetFont("s10", UiFont)
    ApplyEditTheme(gPreviewEdit, theme, theme.ListBg, fg)

    gPreviewPic := guiSnip.Add("Picture", "x" c3x " y" listY " w" c3w " h" previewH " Hidden", "")
    gPreviewBox := {X: c3x, Y: listY, W: c3w, H: previewH}

    ; ---------- Kolumn 3: skicka ----------
    a1Y := listY + previewH + 10
    a1H := 34
    primW := 132
    otherW := Floor((c3w - primW - gap * 3) / 3)

    gRunNormalBtn := AddDarkButton(guiSnip, "x" c3x " y" a1Y " w" primW " h" a1H, "Klistra in", theme, CommonRunButtonClicked.Bind("normal"), "accent", Chr(0xE77F))
    x2 := c3x + primW + gap
    gRunAutotypeBtn := AddDarkButton(guiSnip, "x" x2 " y" a1Y " w" otherW " h" a1H, "Skriv", theme, CommonRunButtonClicked.Bind("autotype"))
    x3 := x2 + otherW + gap
    gRunAsciiBtn := AddDarkButton(guiSnip, "x" x3 " y" a1Y " w" otherW " h" a1H, "ASCII", theme, CommonRunButtonClicked.Bind("ascii"))
    x4 := x3 + otherW + gap
    gRunRawBtn := AddDarkButton(guiSnip, "x" x4 " y" a1Y " w" (c3x + c3w - x4) " h" a1H, "Råtext", theme, CommonRunButtonClicked.Bind("raw"))

    ; ---------- Kolumn 3: kö / fäst / flytta ----------
    a2Y := a1Y + a1H + gap
    a2H := 30
    moveW := 44
    pinW := 146
    queueW := c3w - pinW - moveW * 2 - gap * 3

    gCommonQueueToggleBtn := AddDarkButton(guiSnip, "x" c3x " y" a2Y " w" queueW " h" a2H, "Lägg i kö", theme, CommonQueueToggleClicked, "std", Chr(0xE8FD))
    pinX := c3x + queueW + gap
    gHistoryPinBtn := AddDarkButton(guiSnip, "x" pinX " y" a2Y " w" pinW " h" a2H, "Fäst post", theme, CommonHistoryPinClicked, "std", Chr(0xE718))
    upX := pinX + pinW + gap
    gMoveUpBtn := AddDarkButton(guiSnip, "x" upX " y" a2Y " w" moveW " h" a2H, "", theme, CommonMoveClicked.Bind(-1), "std", Chr(0xE74A))
    gMoveDownBtn := AddDarkButton(guiSnip, "x" (upX + moveW + gap) " y" a2Y " w" moveW " h" a2H, "", theme, CommonMoveClicked.Bind(1), "std", Chr(0xE74B))

    ; ---------- Kolumn 3: kö ----------
    qHeadY := a2Y + a2H + 14
    clearW := 96
    copyW := 100
    guiSnip.SetFont("s10 w600", UiFont)
    gQueueHeaderCtrl := guiSnip.Add("Text", "x" c3x " y" qHeadY " w" (c3w - clearW - copyW - gap * 2) " h" headH " 0x200 c" fg " BackgroundTrans", GetQueueHeaderLabel())
    guiSnip.SetFont("s10 w400", UiFont)
    gCopyQueueBtn := AddDarkButton(guiSnip, "x" (c3x + c3w - clearW - gap - copyW) " y" (qHeadY - 2) " w" copyW " h26", "Kopiera", theme, CopyQueueClicked, "subtle", Chr(0xE8C8))
    gClearQueueBtn := AddDarkButton(guiSnip, "x" (c3x + c3w - clearW) " y" (qHeadY - 2) " w" clearW " h26", "Töm kö", theme, ClearQueueClicked, "subtle", Chr(0xE74D))

    qListY := qHeadY + headH + 6
    qToggleH := 26
    qToggleY := colBottom - qToggleH
    qListH := qToggleY - 8 - qListY

    gQueueLv := guiSnip.Add("ListView", "x" c3x " y" qListY " w" c3w " h" qListH " -Multi -Hdr -E0x200 LV0x10000", ["#", "Källa", "Titel"])
    gQueueLv.OnEvent("ItemSelect", QueueListSelect)
    gQueueLv.OnEvent("Click", QueueListClick)
    gQueueLv.OnEvent("DoubleClick", QueueListDoubleClick)
    ApplyListViewColors(gQueueLv, theme, 21)

    gLoginMode := false
    AddDarkButton(guiSnip, "x" c3x " y" qToggleY " w112 h" qToggleH, "Login  ▾", theme, LoginButtonClicked)
    gQueueClearAfterRunChk := AddToggle(guiSnip, "x" (c3x + 128) " y" qToggleY " w" (c3w - 128) " h" qToggleH, "Töm kö efter körning", theme, gQueueClearAfterRun, QueueClearAfterRunChanged)

    ; ---------- Inställningsrad ----------
    AddSeparatorAt(guiSnip, M, barY - 7, winW - M * 2, theme.Line)

    ctlY := barY + 5
    ctlH := 26

    gKeepGuiOpenChk := AddToggle(guiSnip, "x" M " y" ctlY " w150 h" ctlH, "Behåll öppet", theme, gKeepGuiOpen, GuiKeepOpenChanged)

    bx := M + 162
    gNormalDelayClickChk := AddToggle(guiSnip, "x" bx " y" ctlY " w206 h" ctlH, "Klick före inklistring", theme, gNormalDelayClick, NormalDelayClickChanged)
    bx += 210
    gNormalDelayClickEdit := guiSnip.Add("Edit", "x" bx " y" ctlY " w58 h" ctlH " Number Limit5 Center", gNormalDelayClickMs)
    ApplyEditTheme(gNormalDelayClickEdit, theme)
    gNormalDelayClickEdit.OnEvent("Change", NormalDelayClickMsChanged)
    gNormalDelayClickEdit.OnEvent("LoseFocus", NormalDelayClickMsCommit)
    bx += 62
    guiSnip.Add("Text", "x" bx " y" ctlY " w26 h" ctlH " 0x200 c" dim " BackgroundTrans", "ms")

    bx += 46
    guiSnip.Add("Text", "x" bx " y" ctlY " w112 h" ctlH " 0x200 c" fg " BackgroundTrans", "Skrivfördröjning")
    bx += 116
    gAutotypeDelayEdit := guiSnip.Add("Edit", "x" bx " y" ctlY " w52 h" ctlH " Number Limit4 Center", AutotypeCharDelay)
    ApplyEditTheme(gAutotypeDelayEdit, theme)
    gAutotypeDelayEdit.OnEvent("Change", AutotypeDelayChanged)
    gAutotypeDelayEdit.OnEvent("LoseFocus", AutotypeDelayCommit)
    bx += 56
    guiSnip.Add("Text", "x" bx " y" ctlY " w26 h" ctlH " 0x200 c" dim " BackgroundTrans", "ms")

    ; höger: tangentbord + rdpclip
    icoW := 32
    rx := winW - M - icoW
    AddDarkButton(guiSnip, "x" rx " y" ctlY " w" icoW " h" ctlH, "", theme, RdpClipButtonClicked.Bind("restart"), "std", Chr(0xE72C))
    rx -= icoW + 4
    AddDarkButton(guiSnip, "x" rx " y" ctlY " w" icoW " h" ctlH, "", theme, RdpClipButtonClicked.Bind("stop"), "std", Chr(0xE71A))
    rx -= icoW + 4
    AddDarkButton(guiSnip, "x" rx " y" ctlY " w" icoW " h" ctlH, "", theme, RdpClipButtonClicked.Bind("start"), "std", Chr(0xE768))
    rx -= 136
    gRdpStatusCtrl := guiSnip.Add("Text", "x" rx " y" ctlY " w128 h" ctlH " 0x202 c" dim " BackgroundTrans", RdpClipStatusText())

    rx -= 24 + 42
    AddDarkButton(guiSnip, "x" rx " y" ctlY " w42 h" ctlH, "EN", theme, KeyboardLayoutButtonClicked.Bind("en"))
    rx -= 46
    AddDarkButton(guiSnip, "x" rx " y" ctlY " w42 h" ctlH, "SV", theme, KeyboardLayoutButtonClicked.Bind("sv"))
    rx -= 100
    guiSnip.Add("Text", "x" rx " y" ctlY " w92 h" ctlH " 0x202 c" dim " BackgroundTrans", "Tangentbord")

    ; ---------- Statusrad ----------
    guiSnip.SetFont("s9", UiFont)
    gActiveSourceCtrl := guiSnip.Add("Text", "x" M " y" hintY " w480 h" hintH " 0x200 c" dim " BackgroundTrans", "")
    guiSnip.Add("Text", "x" (M + 490) " y" hintY " w" (winW - M * 2 - 490) " h" hintH " 0x202 c" mute " BackgroundTrans"
        , "Enter kör  ·  Ctrl+Enter skriv  ·  Shift+Enter kö  ·  Ctrl+L login  ·  ↑↓ välj  ·  Ctrl+Tab flik  ·  Dubbelklick råtext  ·  Ctrl+klick kö")
    guiSnip.SetFont("s10", UiFont)

    RefreshSnippetList()
    RefreshHistoryList()
    RefreshQueueList()
    UpdateHistoryPinButton()
    SetActiveSource("clipboard", false)

    guiSnip.OnEvent("Close", GuiClosed)
    guiSnip.OnEvent("Escape", MainGuiEscape)

    guiSnip.OnEvent("Size", MainGuiSize)

    ; Fönstret byggs alltid i grundstorleken. Därefter registreras hur varje kontroll
    ; ska följa med när fönstret ändrar storlek, och sist sätts den sparade storleken.
    layout := {HeadY: headY, BarTop: barY - 8, C2X: c2x, C3X: c3x, A1Y: a1Y, QToggleY: qToggleY
        , RightTopX: M + updW, RightBarX: 860, F1: 0.42}
    sz := GetSavedMainSize()

    if prebuild {
        guiSnip.Show("w" winW " h" winH " x-32000 y-32000 NoActivate")
        ApplyWindowTheme(guiSnip, theme)
        InitMainAnchors(layout)
        if (sz.W != winW || sz.H != winH)
            guiSnip.Show("w" sz.W " h" sz.H " NoActivate")
        guiSnip.Hide()
        return
    }

    guiSnip.Show("w" winW " h" winH " Hide")
    ApplyWindowTheme(guiSnip, theme)
    InitMainAnchors(layout)
    guiSnip.Show("w" sz.W " h" sz.H " " GetSavedGuiPosOpts("Main", sz.W, sz.H))
    SetTimer(ActivateAndFocusMainGui.Bind(guiSnip.Hwnd), -10)
    SetTimer(DeferredClipboardPreview, -40)
}

;==================================================
; Kör nuvarande urklipp
;==================================================
UseClipboardMode(mode) {
    if (mode = "normal") {
        if !ClipboardHasAnyData() {
            ShowMsg "Urklipp är tomt!"
            return
        }

        SetLastRunClipboard()

        keepOpen := PrepareMainGuiForSend()
        try PasteCurrentClipboard()
        finally FinishGuiAfterSend(keepOpen)
        return
    }

    clipText := ""
    try clipText := A_Clipboard
    catch
        clipText := ""

    if (clipText = "") {
        ShowMsg "Urklipp innehåller ingen text för det här läget."
        return
    }

    SetLastRunClipboard()

    keepOpen := PrepareMainGuiForSend()
    try SendSnippet(clipText, mode, false)
    finally FinishGuiAfterSend(keepOpen)
}

;==================================================
; Variabler i snippets
;==================================================
ParseSnippetVariableSpec(definition) {
    parts := StrSplit(definition, "|")
    name := Trim(parts[1])

    spec := {
        Raw: "{{" definition "}}",
        Name: name,
        Kind: "text",
        Options: [],
        Default: ""
    }

    if (name = "")
        return spec

    loopParts := parts.Length
    if (loopParts >= 2) {
        Loop loopParts - 1 {
            idx := A_Index + 1
            part := Trim(parts[idx])

            if RegExMatch(part, "i)^dropdown\s*:(.*)$", &m) {
                spec.Kind := "dropdown"
                spec.Options := ParseSnippetOptionList(m[1])
                continue
            }

            if RegExMatch(part, "i)^radio\s*:(.*)$", &m) {
                spec.Kind := "radio"
                spec.Options := ParseSnippetOptionList(m[1])
                continue
            }

            if RegExMatch(part, "i)^default\s*=(.*)$", &m) {
                spec.Default := Trim(m[1])
                continue
            }
        }
    }

    if ((spec.Kind = "dropdown" || spec.Kind = "radio") && spec.Options.Length = 0)
        spec.Kind := "text"

    return spec
}

ParseSnippetOptionList(raw) {
    options := []

    for _, part in StrSplit(raw, ",") {
        opt := Trim(part)
        if (opt != "")
            options.Push(opt)
    }

    return options
}

;--------------------------------------------------
; Sanering av text som ska mata PCRE (RegExMatch/RegExReplace).
; Inklistrad text kan innehalla ogiltiga UTF-16-kodenheter (ensamma
; surrogater), och da kastar PCRE "PCRE execution error" (-10/-11)
; nar den validerar texten. En UTF-8-roundtrip byter ut alla ogiltiga
; enheter mot U+FFFD (ersattningstecken) medan vanlig text (inkl.
; A-O och emoji) lerpas oforandrad. Verifierat mot alla kraschfall.
;--------------------------------------------------
SanitizeForRegex(s) {
    if (s = "")
        return s

    buf := Buffer(StrPut(s, "UTF-8"))
    StrPut(s, buf, "UTF-8")
    return StrGet(buf, "UTF-8")
}

CollectSnippetVariableSpecs(text) {
    text := SanitizeForRegex(text)
    specs := []
    seen := Map()
    pos := 1

    while pos := RegExMatch(text, "\{\{([^{}]+)\}\}", &m, pos) {
        spec := ParseSnippetVariableSpec(Trim(m[1]))

        ; Namn som börjar med @ är globala variabler och efterfrågas aldrig i dialogen
        if (spec.Name != "" && SubStr(spec.Name, 1, 1) != "@" && !seen.Has(spec.Name)) {
            seen[spec.Name] := true
            specs.Push(spec)
        }

        pos += StrLen(m[0])
    }

    return specs
}

GetSnippetChoiceGroups(text) {
    text := SanitizeForRegex(text)
    groups := []
    seen := Map()
    pos := 1

    while pos := RegExMatch(text, "\[\[([^\[\]]+)\]\]", &m, pos) {
        raw := m[0]
        inner := Trim(m[1])

        if (inner = "REPEAT" || inner = "/REPEAT") {
            pos += StrLen(m[0])
            continue
        }

        if !InStr(inner, ",") {
            pos += StrLen(m[0])
            continue
        }

        if !seen.Has(raw) {
            options := []
            for _, part in StrSplit(inner, ",") {
                opt := Trim(part)
                if (opt != "")
                    options.Push(opt)
            }

            if (options.Length > 0) {
                seen[raw] := true
                groups.Push({Raw: raw, Options: options})
            }
        }

        pos += StrLen(m[0])
    }

    return groups
}

ChoiceGroupCheckboxClicked(state, opt, ctrl, info := "") {
    if ctrl.Value {
        for _, o in state.Order {
            if (o = opt)
                return
        }
        state.Order.Push(opt)
    } else {
        for i, o in state.Order {
            if (o = opt) {
                state.Order.RemoveAt(i)
                return
            }
        }
    }
}

GetChoiceGroupResult(state) {
    out := ""
    for i, opt in state.Order
        out .= (i = 1 ? "" : ", ") . opt
    return out
}

PrettyVarName(varName) {
    label := StrReplace(varName, "_", " ")
    label := StrReplace(label, "-", " ")

    words := StrSplit(label, " ")
    out := ""

    for _, w in words {
        if (w = "")
            continue
        out .= (out = "" ? "" : " ") . StrUpper(SubStr(w, 1, 1)) . SubStr(w, 2)
    }

    return out
}

ParseRepeatBlock(text) {
    text := SanitizeForRegex(text)
    info := {
        HasBlock: false,
        Prefix: text,
        Block: "",
        Suffix: ""
    }

    if RegExMatch(text, "s)\[\[REPEAT\]\](.*?)\[\[/REPEAT\]\]", &m) {
        start := InStr(text, m[0])
        len := StrLen(m[0])

        info.HasBlock := true
        info.Prefix := SubStr(text, 1, start - 1)
        info.Block := m[1]
        info.Suffix := SubStr(text, start + len)
    }

    return info
}

ReplaceSnippetVariables(text, values) {
    text := SanitizeForRegex(text)
    if !IsObject(values)
        return text

    out := ""
    pos := 1

    while pos2 := RegExMatch(text, "\{\{([^{}]+)\}\}", &m, pos) {
        out .= SubStr(text, pos, pos2 - pos)

        spec := ParseSnippetVariableSpec(Trim(m[1]))
        if (spec.Name != "" && values.Has(spec.Name))
            out .= values[spec.Name]
        else
            out .= m[0]

        pos := pos2 + StrLen(m[0])
    }

    out .= SubStr(text, pos)
    return out
}

ApplyDropDownTheme(ctrl, theme) {
    dark := (theme.Mode = "dark")

    try RegisterCtlTheme(ctrl, theme, theme.EditBg, theme.Fg)
    try DllCall("uxtheme\SetWindowTheme", "ptr", ctrl.Hwnd, "wstr", (dark ? "DarkMode_CFD" : "CFD"), "ptr", 0)

    ; Själva listan som fälls ut är ett eget fönster
    try {
        cbi := Buffer(40 + A_PtrSize * 3, 0)
        NumPut("UInt", cbi.Size, cbi, 0)

        if DllCall("user32\GetComboBoxInfo", "ptr", ctrl.Hwnd, "ptr", cbi, "int") {
            hList := NumGet(cbi, 40 + A_PtrSize * 2, "ptr")

            if hList {
                AllowDarkForHwnd(hList, dark)
                DllCall("uxtheme\SetWindowTheme", "ptr", hList, "wstr", (dark ? "DarkMode_Explorer" : "Explorer"), "ptr", 0)
            }
        }
    }

    try DllCall("InvalidateRect", "ptr", ctrl.Hwnd, "ptr", 0, "int", true)
}

FindSnippetOptionIndex(options, wanted) {
    if (wanted = "")
        return 0

    for i, opt in options {
        if (StrLower(opt) = StrLower(wanted))
            return i
    }

    return 0
}

AddVariableInputRowAt(form, spec, theme, inputs, labelW, inputW, rowH, startY, ctrls := 0, allowAutoDefault := false) {
    focusCtrl := 0

    lbl := form.Add("Text", "xm y" startY " w" labelW " h" rowH " 0x200 c" theme.Fg " BackgroundTrans", PrettyVarName(spec.Name))
    if IsObject(ctrls)
        ctrls.Push(lbl)

    y := startY

    switch spec.Kind {
        case "dropdown":
            ddl := form.Add("DropDownList", "x+8 yp w" inputW, spec.Options)
            ApplyDropDownTheme(ddl, theme)

            idx := FindSnippetOptionIndex(spec.Options, spec.Default)
            if (idx > 0)
                ddl.Choose(idx)
            else if (allowAutoDefault && spec.Options.Length > 0)
                ddl.Choose(1)

            if IsObject(ctrls)
                ctrls.Push(ddl)

            inputs[spec.Name] := {Kind: "dropdown", Ctrl: ddl, Options: spec.Options, Spec: spec}
            focusCtrl := ddl
            y += rowH + 8

        case "radio":
            radioItems := []
            y += rowH + 2

            for i, opt in spec.Options {
                optStr := "xm+16 y" y " w" inputW " h" rowH " c" theme.Fg
                if (i = 1)
                    optStr .= " Group"

                rb := form.Add("Radio", optStr, opt)
                ApplyCheckTheme(rb, theme)

                if (spec.Default != "" && StrLower(opt) = StrLower(spec.Default))
                    rb.Value := 1
                else if (allowAutoDefault && spec.Default = "" && i = 1)
                    rb.Value := 1

                if IsObject(ctrls)
                    ctrls.Push(rb)

                radioItems.Push({Ctrl: rb, Text: opt})
                if !IsObject(focusCtrl)
                    focusCtrl := rb

                y += rowH + 2
            }

            y += 4
            inputs[spec.Name] := {Kind: "radio", Radios: radioItems, Options: spec.Options, Spec: spec}

        default:
            mem := IsSecretVariableName(spec.Name) ? [] : GetVarMemory(spec.Name)

            if (mem.Length > 0) {
                ; Textfält med minne: rullista över de senaste värdena som också går att skriva i
                cbo := form.Add("ComboBox", "x+8 yp w" inputW, mem)
                ApplyDropDownTheme(cbo, theme)

                startVal := (spec.Default != "") ? spec.Default : mem[1]
                try ControlSetText(startVal, cbo)

                if IsObject(ctrls)
                    ctrls.Push(cbo)

                inputs[spec.Name] := {Kind: "text", Ctrl: cbo, Spec: spec, IsCombo: true}
                focusCtrl := cbo
            } else {
                edt := form.Add("Edit", "x+8 yp w" inputW " h" rowH)
                ApplyEditTheme(edt, theme)

                if (spec.Default != "")
                    edt.Value := spec.Default

                if IsObject(ctrls)
                    ctrls.Push(edt)

                inputs[spec.Name] := {Kind: "text", Ctrl: edt, Spec: spec}
                focusCtrl := edt
            }

            y += rowH + 8
    }

    return {NextY: y, Focus: focusCtrl}
}

GetVariableInputValue(entry) {
    switch entry.Kind {
        case "dropdown":
            try return entry.Ctrl.Text
            catch
                return ""

        case "radio":
            for _, rb in entry.Radios {
                try {
                    if rb.Ctrl.Value
                        return rb.Text
                }
            }
            return ""

        default:
            if (entry.HasOwnProp("IsCombo") && entry.IsCombo) {
                try return entry.Ctrl.Text
                catch
                    return ""
            }

            try return entry.Ctrl.Value
            catch
                return ""
    }
}

CollectVariableInputValues(inputs, specs) {
    values := Map()

    for _, spec in specs {
        if inputs.Has(spec.Name)
            values[spec.Name] := GetVariableInputValue(inputs[spec.Name])
    }

    return values
}

FillSnippetVariablesSimple(text, &cancelled := false, dialogTitle := "Fyll i variabler") {
    cancelled := false
    specs := CollectSnippetVariableSpecs(text)
    choiceGroups := GetSnippetChoiceGroups(text)

    if (specs.Length = 0 && choiceGroups.Length = 0)
        return text

    InitOwnerDrawButtons()
    theme := GetCachedTheme()

    form := Gui("+AlwaysOnTop -Resize", dialogTitle)
    form.MarginX := 12
    form.MarginY := 12
    form.BackColor := theme.Bg
    form.SetFont("s10", UiFont)

    AddColorBarAt(form, 0, 0, 800, 4, theme.AccentTop)

    form.Add("Text", "xm ym c" theme.Fg " BackgroundTrans", "Fyll i värden för vald snippet:")

    inputs := Map()
    state := {
        Submitted: false,
        Values: Map()
    }

    labelW := 150
    inputW := 560
    rowH := 26
    curY := 36
    firstFocus := 0

    for _, spec in specs {
        row := AddVariableInputRowAt(form, spec, theme, inputs, labelW, inputW, rowH, curY, 0, false)
        curY := row.NextY

        if !IsObject(firstFocus) && IsObject(row.Focus)
            firstFocus := row.Focus
    }

    choiceStates := []
    for gIdx, group in choiceGroups {
        groupLabel := (choiceGroups.Length > 1) ? "Val " gIdx " (kryssa i önskad ordning):" : "Val (kryssa i önskad ordning):"
        form.Add("Text", "xm y" curY " w430 h" rowH " 0x200 c" theme.Fg " BackgroundTrans", groupLabel)
        curY += rowH + 2

        cs := {Group: group, Checks: Map(), Order: []}

        for _, opt in group.Options {
            chk := form.Add("CheckBox", "xm+16 y" curY " w360 h" rowH " c" theme.Fg, opt)
            ApplyCheckTheme(chk, theme)
            chk.OnEvent("Click", ChoiceGroupCheckboxClicked.Bind(cs, opt))
            cs.Checks[opt] := chk
            curY += rowH + 2
        }

        choiceStates.Push(cs)
        curY += 6
    }

    AddDarkButton(form, "xm y" curY " w90 h26 Default", "OK", theme, VariableFormSubmit.Bind(inputs, specs, state, form))
    AddDarkButton(form, "x+8 yp w90 h26", "Avbryt", theme, VariableFormCancel.Bind(state, form))

    form.OnEvent("Close", VariableFormCancel.Bind(state, form))
    form.OnEvent("Escape", VariableFormCancel.Bind(state, form))

    form.Show("AutoSize Center")
    ApplyWindowTheme(form, theme)

    if IsObject(firstFocus)
        try firstFocus.Focus()

    formHwnd := form.Hwnd
    WinWaitClose("ahk_id " formHwnd)

    if !state.Submitted {
        cancelled := true
        return text
    }

    text := ReplaceSnippetVariables(text, state.Values)

    for _, cs in choiceStates
        text := StrReplace(text, cs.Group.Raw, GetChoiceGroupResult(cs))

    return text
}

RepeatDialogMoveButtons(state) {
    y := state.NextY + 4

    if IsObject(state.AddBtn) {
        state.AddBtn.GetPos(&x1, &y1, &w1, &h1)
        state.AddBtn.Move(x1, y, w1, h1)
    }

    if IsObject(state.OkBtn) {
        state.OkBtn.GetPos(&x2, &y2, &w2, &h2)
        state.OkBtn.Move(x2, y, w2, h2)
    }

    if IsObject(state.CancelBtn) {
        state.CancelBtn.GetPos(&x3, &y3, &w3, &h3)
        state.CancelBtn.Move(x3, y, w3, h3)
    }
}

RepeatDialogAddRow(state, *) {
    form := state.Form
    theme := state.Theme

    rowIndex := state.Rows.Length + 1
    y := state.NextY

    rowCtrls := []
    rowInputs := Map()
    firstFocus := 0

    hdr := form.Add("Text", "xm y" y " c" theme.Fg " BackgroundTrans", "Post " rowIndex)
    rowCtrls.Push(hdr)
    y += 20

    for _, spec in state.Specs {
        row := AddVariableInputRowAt(form, spec, theme, rowInputs, state.LabelW, state.InputW, state.RowH, y, rowCtrls, false)
        y := row.NextY

        if !IsObject(firstFocus) && IsObject(row.Focus)
            firstFocus := row.Focus
    }

    state.Rows.Push({
        Ctrls: rowCtrls,
        Inputs: rowInputs
    })

    state.NextY := y + 8
    RepeatDialogMoveButtons(state)

    if DllCall("user32\IsWindowVisible", "ptr", form.Hwnd, "int")
        try form.Show("AutoSize")
    if IsObject(firstFocus)
        try firstFocus.Focus()
}

VariableRepeatFormSubmit(standardInputs, normalSpecs, repeatState, state, form, *) {
    standardValues := CollectVariableInputValues(standardInputs, normalSpecs)
    repeatRows := []

    for _, row in repeatState.Rows {
        rowValues := CollectVariableInputValues(row.Inputs, repeatState.Specs)
        hasData := false

        for _, spec in repeatState.Specs {
            val := rowValues.Has(spec.Name) ? rowValues[spec.Name] : ""
            if (Trim(val) != "") {
                hasData := true
                break
            }
        }

        if hasData
            repeatRows.Push(rowValues)
    }

    RememberFormValues(standardValues, normalSpecs)
    for _, rowValues in repeatRows
        RememberFormValues(rowValues, repeatState.Specs)
    SaveVariableMemory()

    state.StandardValues := standardValues
    state.RepeatRows := repeatRows
    state.Submitted := true

    try form.Destroy()
}

; Fyller i variabler via dialogen och expanderar sedan globala variabler ({{@datum}} m.fl.)
FillSnippetVariables(text, &cancelled := false, dialogTitle := "Fyll i variabler") {
    result := FillSnippetVariablesCore(text, &cancelled, dialogTitle)

    if cancelled
        return result

    return ExpandGlobalVariables(result)
}

FillSnippetVariablesCore(text, &cancelled := false, dialogTitle := "Fyll i variabler") {
    cancelled := false

    repeatInfo := ParseRepeatBlock(text)

    if !repeatInfo.HasBlock
        return FillSnippetVariablesSimple(text, &cancelled, dialogTitle)

    normalSpecs := CollectSnippetVariableSpecs(repeatInfo.Prefix . repeatInfo.Suffix)
    repeatSpecs := CollectSnippetVariableSpecs(repeatInfo.Block)

    if (repeatSpecs.Length = 0) {
        plainText := StrReplace(text, "[[REPEAT]]", "")
        plainText := StrReplace(plainText, "[[/REPEAT]]", "")
        return FillSnippetVariablesSimple(plainText, &cancelled, dialogTitle)
    }

    choiceGroups := GetSnippetChoiceGroups(repeatInfo.Prefix . repeatInfo.Suffix)

    InitOwnerDrawButtons()
    theme := GetCachedTheme()

    form := Gui("+AlwaysOnTop -Resize", dialogTitle)
    form.MarginX := 12
    form.MarginY := 12
    form.BackColor := theme.Bg
    form.SetFont("s10", UiFont)

    AddColorBarAt(form, 0, 0, 800, 4, theme.AccentTop)

    form.Add("Text", "xm ym c" theme.Fg " BackgroundTrans", "Fyll i värden för vald snippet:")

    labelW := 150
    inputW := 560
    rowH := 26
    curY := 36

    standardInputs := Map()
    submitState := {
        Submitted: false,
        StandardValues: Map(),
        RepeatRows: []
    }

    firstFocus := 0

    if (normalSpecs.Length > 0) {
        for _, spec in normalSpecs {
            row := AddVariableInputRowAt(form, spec, theme, standardInputs, labelW, inputW, rowH, curY, 0, false)
            curY := row.NextY

            if !IsObject(firstFocus) && IsObject(row.Focus)
                firstFocus := row.Focus
        }

        curY += 4
    }

    choiceStates := []
    if (choiceGroups.Length > 0) {
        for gIdx, group in choiceGroups {
            groupLabel := (choiceGroups.Length > 1) ? "Val " gIdx " (kryssa i önskad ordning):" : "Val (kryssa i önskad ordning):"
            form.Add("Text", "xm y" curY " w430 h" rowH " 0x200 c" theme.Fg " BackgroundTrans", groupLabel)
            curY += rowH + 2

            cs := {Group: group, Checks: Map(), Order: []}

            for _, opt in group.Options {
                chk := form.Add("CheckBox", "xm+16 y" curY " w360 h" rowH " c" theme.Fg, opt)
            ApplyCheckTheme(chk, theme)
                chk.OnEvent("Click", ChoiceGroupCheckboxClicked.Bind(cs, opt))
                cs.Checks[opt] := chk
                curY += rowH + 2
            }

            choiceStates.Push(cs)
            curY += 6
        }
    }

    form.Add("Text", "xm y" curY " c" theme.Fg " BackgroundTrans", "Poster som kan upprepas:")
    curY += 22

    repeatState := {
        Form: form,
        Theme: theme,
        Specs: repeatSpecs,
        Rows: [],
        NextY: curY,
        LabelW: labelW,
        InputW: inputW,
        RowH: rowH,
        AddBtn: 0,
        OkBtn: 0,
        CancelBtn: 0
    }

    RepeatDialogAddRow(repeatState)

    btnY := repeatState.NextY + 4

    repeatState.AddBtn := AddDarkButton(form, "xm y" btnY " w140 h26", "Lägg till en till", theme, RepeatDialogAddRow.Bind(repeatState))
    repeatState.OkBtn := AddDarkButton(form, "x+20 yp w90 h26 Default", "OK", theme, VariableRepeatFormSubmit.Bind(standardInputs, normalSpecs, repeatState, submitState, form))
    repeatState.CancelBtn := AddDarkButton(form, "x+8 yp w90 h26", "Avbryt", theme, VariableFormCancel.Bind(submitState, form))

    form.OnEvent("Close", VariableFormCancel.Bind(submitState, form))
    form.OnEvent("Escape", VariableFormCancel.Bind(submitState, form))

    form.Show("AutoSize Center")
    ApplyWindowTheme(form, theme)

    if IsObject(firstFocus)
        try firstFocus.Focus()

    formHwnd := form.Hwnd
    WinWaitClose("ahk_id " formHwnd)

    if !submitState.Submitted {
        cancelled := true
        return text
    }

    prefixText := ReplaceSnippetVariables(repeatInfo.Prefix, submitState.StandardValues)
    blockText := Trim(ReplaceSnippetVariables(repeatInfo.Block, submitState.StandardValues), "`r`n")
    suffixText := LTrim(ReplaceSnippetVariables(repeatInfo.Suffix, submitState.StandardValues), "`r`n")

    out := prefixText

    if (submitState.RepeatRows.Length > 0) {
        if !RegExMatch(out, "(\r\n|\n)$")
            out .= "`n"

        for _, rowValues in submitState.RepeatRows
            out .= ReplaceSnippetVariables(blockText, rowValues) "`n"
    }

    out .= suffixText

    for _, cs in choiceStates
        out := StrReplace(out, cs.Group.Raw, GetChoiceGroupResult(cs))

    return out
}

VariableFormSubmit(inputs, specs, state, form, *) {
    state.Values := CollectVariableInputValues(inputs, specs)
    RememberFormValues(state.Values, specs)
    SaveVariableMemory()
    state.Submitted := true
    try form.Destroy()
}

VariableFormCancel(state, form, *) {
    state.Submitted := false
    try form.Destroy()
}

;==================================================
; Kommando-skapare
;==================================================
OpenCommandCreatorHotkey(*) {
    try {
        ShowCommandCreator()
    } catch as err {
        ShowMsg("Kommando-skaparen kunde inte öppnas:`n`n" err.Message "`n`nRad: " err.Line, "Fel", "Iconx")
    }
}

ShowCommandCreator() {
    global guiCmdCreator, gCmdCreatorEdit, gCmdCreatorKeepOpen, gCmdCreatorKeepOpenChk, UiFont, MonoFont

    CaptureTargetWindow()

    if IsObject(guiCmdCreator) {
        try guiCmdCreator.Show()
        try gCmdCreatorEdit.Focus()
        return
    }

    InitOwnerDrawButtons()
    theme := GetCachedTheme()

    winW := 700
    winH := 450
    margin := 16
    gap := 8
    btnH := 32

    guiCmdCreator := Gui("+AlwaysOnTop -Resize", "Kommando-skapare")
    guiCmdCreator.MarginX := margin
    guiCmdCreator.MarginY := margin
    guiCmdCreator.BackColor := theme.Bg
    guiCmdCreator.SetFont("s10 c" theme.Fg, UiFont)

    guiCmdCreator.Add("Text", "xm y12 w" (winW - margin * 2) " h40 c" theme.FgDim " BackgroundTrans"
        , "Skriv eller klistra in text/kommandon. Använd {{VARIABEL}} för fält som ska fyllas i. Samma variabelnamn frågas bara en gång.")

    editY := 58
    editH := winH - editY - btnH - margin - 12

    guiCmdCreator.SetFont("s10", MonoFont)
    gCmdCreatorEdit := guiCmdCreator.Add("Edit", "xm y" editY " w" (winW - margin * 2) " h" editH " Multi -Wrap HScroll VScroll -E0x200", "")
    ApplyEditTheme(gCmdCreatorEdit, theme, theme.ListBg, theme.Fg)
    guiCmdCreator.SetFont("s10", UiFont)

    btnY := editY + editH + 12
    primW := 118
    runW := 84

    x1 := margin
    x2 := x1 + primW + gap
    x3 := x2 + runW + gap
    x4 := x3 + runW + gap
    x5 := x4 + runW + gap

    AddDarkButton(guiCmdCreator, "x" x1 " y" btnY " w" primW " h" btnH, "Klistra in", theme, CmdCreatorRunClicked.Bind("normal"), "accent", Chr(0xE77F))
    AddDarkButton(guiCmdCreator, "x" x2 " y" btnY " w" runW " h" btnH, "Skriv", theme, CmdCreatorRunClicked.Bind("autotype"))
    AddDarkButton(guiCmdCreator, "x" x3 " y" btnY " w" runW " h" btnH, "ASCII", theme, CmdCreatorRunClicked.Bind("ascii"))
    AddDarkButton(guiCmdCreator, "x" x4 " y" btnY " w" runW " h" btnH, "Råtext", theme, CmdCreatorRunClicked.Bind("raw"))
    AddDarkButton(guiCmdCreator, "x" x5 " y" btnY " w" runW " h" btnH, "Rensa", theme, CmdCreatorClearClicked, "subtle")

    keepX := x5 + runW + gap + 8
    gCmdCreatorKeepOpenChk := AddToggle(guiCmdCreator, "x" keepX " y" (btnY + 3) " w" (winW - margin - keepX) " h26", "Behåll öppet", theme, gCmdCreatorKeepOpen, CmdCreatorKeepOpenChanged)

    guiCmdCreator.OnEvent("Close", CmdCreatorClosed)
    guiCmdCreator.OnEvent("Escape", CmdCreatorClosed)

    guiCmdCreator.Show("w" winW " h" winH " " GetSavedGuiPosOpts("CmdCreator", winW, winH))
    ApplyWindowTheme(guiCmdCreator, theme)
    try gCmdCreatorEdit.Focus()
}

CmdCreatorKeepOpenChanged(state, *) {
    global gCmdCreatorKeepOpen
    gCmdCreatorKeepOpen := state ? true : false
}

CmdCreatorClearClicked(btn := "", info := "") {
    global gCmdCreatorEdit

    if IsObject(gCmdCreatorEdit) {
        gCmdCreatorEdit.Value := ""
        try gCmdCreatorEdit.Focus()
    }
}

CmdCreatorClosed(*) {
    global guiCmdCreator, gCmdCreatorEdit, gCmdCreatorKeepOpenChk

    SaveGuiPosition(guiCmdCreator, "CmdCreator")

    g := guiCmdCreator
    guiCmdCreator := 0
    gCmdCreatorEdit := 0
    gCmdCreatorKeepOpenChk := 0

    if IsObject(g)
        try g.Destroy()
}

CmdCreatorRunClicked(mode, btn := "", info := "") {
    global guiCmdCreator, gCmdCreatorEdit, gCmdCreatorKeepOpen, gUseStoredTarget

    if !IsObject(gCmdCreatorEdit)
        return

    rawText := gCmdCreatorEdit.Value

    if (Trim(rawText) = "") {
        ShowMsg "Skriv in text eller kommando först."
        return
    }

    keepCreatorOpen := gCmdCreatorKeepOpen

    if IsObject(guiCmdCreator)
        guiCmdCreator.Hide()

    cancelled := false
    filledText := FillSnippetVariables(rawText, &cancelled, "Fyll i variabler")

    if cancelled {
        if (keepCreatorOpen && IsObject(guiCmdCreator)) {
            guiCmdCreator.Show()
            try gCmdCreatorEdit.Focus()
        }
        return
    }

    gUseStoredTarget := true
    try SendSnippet(filledText, mode, true)
    finally gUseStoredTarget := false

    if (keepCreatorOpen && IsObject(guiCmdCreator)) {
        guiCmdCreator.Show()
        try gCmdCreatorEdit.Focus()
    }
}

;==================================================
; Skriv vald text
;==================================================
; processKeys: {Tab} och {Enter} i texten skickas som tangenttryck (gäller snippets,
; kö och kommando-skaparen - inte urklipp/historik eller login-sekvensen)
SendSnippet(text, mode, useTempClipboard := true, saveToHistory := true, processKeys := -1) {
    global abortScript, SaveSentSnippetsToHistory
    abortScript := false

    if (text = "") {
        ShowMsg "Texten är tom!"
        return
    }

    if (processKeys = -1)
        processKeys := useTempClipboard

    if (useTempClipboard && saveToHistory && SaveSentSnippetsToHistory)
        SaveClipboardHistoryEntry(text)

    text := SanitizeForRegex(text)
    hasKeys := (processKeys && RegExMatch(text, "i)\{(Tab|Enter)\}")) ? true : false

    switch mode {
        case "normal":
            if !useTempClipboard
                PasteCurrentClipboard()
            else if hasKeys
                PasteTextWithKeys(text)
            else
                PasteText(text)
        case "raw":
            SendDirect_Raw(hasKeys ? KeyTokensToChars(text) : text)
        case "autotype":
            SendDirect_Autotype(hasKeys ? KeyTokensToChars(text) : text)
        case "ascii":
            SendDirect_ASCII(hasKeys ? KeyTokensToChars(text) : text)
    }
}

PasteText(text) {
    oldClip := ClipboardAll()
    SetClipboardAnySilently(text, true)

    WaitForModifiersReleased()
    EnsureTargetWindowActive()

    if !DoNormalDelayClick() {
        SetClipboardAnySilently(oldClip, false)
        return
    }

    Sleep 40
    Send "^v"
    Sleep 250
    SetClipboardAnySilently(oldClip, false)
}

PasteCurrentClipboard() {
    if !ClipboardHasAnyData() {
        ShowMsg "Urklipp är tomt!"
        return
    }

    WaitForModifiersReleased()
    EnsureTargetWindowActive()

    if !DoNormalDelayClick()
        return

    Sleep 40
    Send "^v"
}

SetClipboardAnySilently(value, waitForText := false) {
    global gIgnoreClipboardChange, gIgnoreClipboardUntil

    gIgnoreClipboardChange := true

    try {
        if (Type(value) = "Buffer")
            A_Clipboard := ClipboardAll(value)
        else
            A_Clipboard := value

        if waitForText
            ClipWait 0.5

        Sleep 30
    } finally {
        ; Sena clipboard-notiser (långsam dator/RDP) ska inte hamna i historiken
        gIgnoreClipboardUntil := A_TickCount + 200
        gIgnoreClipboardChange := false
    }
}

GetLatestOwnClipboardItem() {
    LoadClipboardHistory()
    return GetMostRecentHistoryItem()
}

GetLatestTwoUnpinnedClipboardItems() {
    global gClipHistory

    LoadClipboardHistory()

    latest := []

    for _, item in gClipHistory {
        if item.Pinned
            continue

        latest.Push(item)

        if (latest.Length >= 2)
            break
    }

    if (latest.Length < 2)
        return 0

    return [latest[2], latest[1]]
}

UseLatestTwoUnpinnedClipboardItemsLoginHotkey() {
    items := GetLatestTwoUnpinnedClipboardItems()

    if !IsObject(items) || items.Length < 2 {
        ShowMsg "Det finns inte två senaste ej fästa poster i urklippshistoriken ännu."
        return
    }

    if (items[1].Type != "text" || items[2].Type != "text") {
        ShowMsg "Login-snabbkommandot kräver två textposter."
        return
    }

    firstText := items[1].Text
    secondText := items[2].Text

    if (firstText = "" || secondText = "") {
        ShowMsg "En av de två senaste ej fästa posterna är tom."
        return
    }

    SendLoginSequence([firstText, secondText], "raw", false)
}

UseLatestUnpinnedClipboardItemEnterHotkey() {
    global gClipHistory, abortScript

    LoadClipboardHistory()

    latestItem := 0

    for _, item in gClipHistory {
        if item.Pinned
            continue

        latestItem := item
        break
    }

    if !IsObject(latestItem) {
        ShowMsg "Det finns ingen senaste ej fäst post i urklippshistoriken."
        return
    }

    if (latestItem.Type != "text") {
        ShowMsg "Den senaste ej fästa posten är inte text."
        return
    }

    text := latestItem.Text

    if (text = "") {
        ShowMsg "Den senaste ej fästa posten är tom."
        return
    }

    SendSnippet(text, "raw", false)

    if abortScript
        return

    Sleep 100
    SendEvent("{Enter}")
}

UseLatestOwnClipboardHotkey(mode) {
    item := GetLatestOwnClipboardItem()

    if !IsObject(item) {
        ShowMsg "Din egen urklippshistorik är tom!"
        return
    }

    if (item.Type != "text" && mode != "normal") {
        ShowMsg "Den senaste posten är inte text. Använd normal inklistring."
        return
    }

    SetLastRunHistory(item.File)
    RunHistoryItem(item, mode)
}

GetClipboardHistoryItemByPosition(n) {
    global gClipHistory

    LoadClipboardHistory()

    if (n < 1 || n > gClipHistory.Length)
        return 0

    return gClipHistory[n]
}

UseClipboardHistoryByIndexHotkey(n, mode := "normal") {
    item := GetClipboardHistoryItemByPosition(n)

    if !IsObject(item) {
        ShowMsg "Ingen post nummer " n " i urklippshistoriken."
        return
    }

    if (item.Type != "text" && mode != "normal") {
        ShowMsg "Post nummer " n " är inte text. Använd normal inklistring."
        return
    }

    SetLastRunHistory(item.File)
    RunHistoryItem(item, mode)
}

UseWindowsClipboardHotkey(mode) {
    if (mode = "normal") {
        if !ClipboardHasAnyData() {
            ShowMsg "Urklipp är tomt!"
            return
        }

        SetLastRunClipboard()
        PasteCurrentClipboard()
        return
    }

    clipText := ""
    try clipText := A_Clipboard
    catch
        clipText := ""

    if (clipText = "") {
        ShowMsg "Urklipp innehåller ingen text för det här läget."
        return
    }

    SetLastRunClipboard()
    SendSnippet(clipText, mode, false)
}

;==================================================
; Tema
;==================================================
InitDarkUxTheme() {
    static done := false
    if done
        return
    done := true

    try DllCall("uxtheme\#135", "int", 1, "int")
    try DllCall("uxtheme\#136")

    OnMessage(0x0133, WM_CTLCOLOR_DARK)
    OnMessage(0x0134, WM_CTLCOLOR_DARK)
    OnMessage(0x0135, WM_CTLCOLOR_DARK)
    OnMessage(0x0138, WM_CTLCOLOR_DARK)
    OnMessage(0x004E, WM_NOTIFY_DARK_HEADERS)
    OnMessage(0x0200, WM_MOUSEMOVE_BTN)
    OnMessage(0x02A3, WM_MOUSELEAVE_BTN)
}

AllowDarkForHwnd(hwnd, enable := true) {
    try DllCall("uxtheme\#133", "ptr", hwnd, "int", enable ? 1 : 0)
}

GetThemeBrush(hex) {
    global gBrushCache

    if !gBrushCache.Has(hex)
        gBrushCache[hex] := DllCall("gdi32\CreateSolidBrush", "uint", ColorRef(hex), "ptr")

    return gBrushCache[hex]
}

RegisterCtlTheme(ctrl, theme, bg := "", fg := "") {
    global gCtlColors

    if !IsObject(ctrl)
        return

    if (bg = "")
        bg := theme.EditBg
    if (fg = "")
        fg := theme.Fg

    gCtlColors[ctrl.Hwnd] := {Bg: bg, Fg: fg}
    AllowDarkForHwnd(ctrl.Hwnd, theme.Mode = "dark")
    DllCall("InvalidateRect", "ptr", ctrl.Hwnd, "ptr", 0, "int", true)
}

WM_CTLCOLOR_DARK(wParam, lParam, msg, hwnd) {
    global gCtlColors

    if (!IsSet(gCtlColors) || !gCtlColors.Has(lParam))
        return

    cfg := gCtlColors[lParam]

    DllCall("gdi32\SetTextColor", "ptr", wParam, "uint", ColorRef(cfg.Fg))
    DllCall("gdi32\SetBkColor",   "ptr", wParam, "uint", ColorRef(cfg.Bg))
    ; Redigeringsfält måste använda OPAQUE, annars blir text kvar/suddig vid skrivning och radering
    DllCall("gdi32\SetBkMode",    "ptr", wParam, "int", (msg = 0x0133) ? 2 : 1)

    return GetThemeBrush(cfg.Bg)
}

GetSystemTheme() {
    try light := RegRead("HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "AppsUseLightTheme")
    catch
        light := 1

    return light ? "light" : "dark"
}

DwordArgbToHex(dword) {
    dword := dword & 0xFFFFFFFF
    r := (dword >> 16) & 0xFF
    g := (dword >> 8) & 0xFF
    b := dword & 0xFF
    return Format("{:02X}{:02X}{:02X}", r, g, b)
}

DwordBgrToHex(dword) {
    dword := dword & 0xFFFFFFFF
    r := dword & 0xFF
    g := (dword >> 8) & 0xFF
    b := (dword >> 16) & 0xFF
    return Format("{:02X}{:02X}{:02X}", r, g, b)
}

GetWindowsAccentHex() {
    try {
        val := RegRead("HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "AccentColorMenu")
        if (val != "")
            return DwordBgrToHex(val + 0)
    } catch {
    }

    try {
        val := RegRead("HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "StartColorMenu")
        if (val != "")
            return DwordBgrToHex(val + 0)
    } catch {
    }

    try {
        val := RegRead("HKEY_CURRENT_USER\Software\Microsoft\Windows\DWM", "ColorizationColor")
        if (val != "")
            return DwordArgbToHex(val + 0)
    } catch {
    }

    try {
        color := 0
        opaque := 0
        if (DllCall("dwmapi\DwmGetColorizationColor", "UInt*", color, "Int*", opaque, "Int") = 0)
            return DwordArgbToHex(color)
    } catch {
    }

    return ""
}

MixHex(hex1, hex2, ratio := 0.5) {
    hex1 := StrReplace(hex1, "#")
    hex2 := StrReplace(hex2, "#")

    ratio := Max(0, Min(1, ratio))

    r1 := ("0x" SubStr(hex1, 1, 2)) + 0
    g1 := ("0x" SubStr(hex1, 3, 2)) + 0
    b1 := ("0x" SubStr(hex1, 5, 2)) + 0

    r2 := ("0x" SubStr(hex2, 1, 2)) + 0
    g2 := ("0x" SubStr(hex2, 3, 2)) + 0
    b2 := ("0x" SubStr(hex2, 5, 2)) + 0

    r := Round(r1 + (r2 - r1) * ratio)
    g := Round(g1 + (g2 - g1) * ratio)
    b := Round(b1 + (b2 - b1) * ratio)

    return Format("{:02X}{:02X}{:02X}", r, g, b)
}

; (ersatt av knapptyper - se AddDarkButton)
HexLuma(hex) {
    hex := StrReplace(hex, "#")
    r := ("0x" SubStr(hex, 1, 2)) + 0
    g := ("0x" SubStr(hex, 3, 2)) + 0
    b := ("0x" SubStr(hex, 5, 2)) + 0
    return (0.299 * r + 0.587 * g + 0.114 * b) / 255
}

GetCachedTheme() {
    global gTheme

    if !IsObject(gTheme)
        gTheme := GetThemeColors()

    return gTheme
}

; Färgerna följer Windows 11 (WinUI): neutral bas, ytor i lager och systemets accentfärg
; bara på det som är primärt (vald flik, primär knapp, påslagna växlar).
GetThemeColors() {
    mode := GetSystemTheme()
    sysAccent := GetWindowsAccentHex()

    if (sysAccent = "")
        sysAccent := "4C8DDB"

    if (mode = "dark") {
        bg := "202020"
        accent := MixHex(sysAccent, "FFFFFF", 0.30)

        t := {
            Mode:          "dark",
            Bg:            bg,
            Surface:       "272727",
            Surface2:      "2D2D2D",
            EditBg:        "2D2D2D",
            ListBg:        "272727",
            Fg:            "FFFFFF",
            FgDim:         "C5C5C5",
            FgMute:        "8E8E8E",
            Line:          "383838",
            HeaderBg:      "2D2D2D",

            BtnBorder:     "3F3F3F",
            BtnBg:         "2D2D2D",
            BtnBgHot:      "373737",
            BtnBgPressed:  "292929",
            BtnBgDisabled: "262626",
            BtnFg:         "FFFFFF",
            BtnFgDisabled: "6E6E6E",
            SubtleHot:     "303030",
            SubtlePressed: "2A2A2A",
            WinBorder:     "3F3F3F"
        }
    } else {
        bg := "F3F3F3"
        accent := sysAccent

        t := {
            Mode:          "light",
            Bg:            bg,
            Surface:       "FAFAFA",
            Surface2:      "EDEDED",
            EditBg:        "FFFFFF",
            ListBg:        "FFFFFF",
            Fg:            "1B1B1B",
            FgDim:         "5C5C5C",
            FgMute:        "8A8A8A",
            Line:          "DEDEDE",
            HeaderBg:      "EDEDED",

            BtnBorder:     "D2D2D2",
            BtnBg:         "FBFBFB",
            BtnBgHot:      "F3F3F3",
            BtnBgPressed:  "EAEAEA",
            BtnBgDisabled: "F1F1F1",
            BtnFg:         "1B1B1B",
            BtnFgDisabled: "A3A3A3",
            SubtleHot:     "E8E8E8",
            SubtlePressed: "DFDFDF",
            WinBorder:     "CFCFCF"
        }
    }

    t.Accent        := accent
    t.AccentHover   := MixHex(accent, bg, 0.12)
    t.AccentPressed := MixHex(accent, bg, 0.26)
    t.AccentSoft    := MixHex(bg, accent, 0.35)
    t.AccentFg      := (HexLuma(accent) > 0.55) ? "000000" : "FFFFFF"
    t.AccentLine    := t.Line
    t.AccentTop     := bg
    t.BorderAccent  := t.WinBorder
    t.CaptionBg     := bg
    t.CaptionFg     := t.Fg

    ; gul "uppdatering tillgänglig"-knapp
    t.Warn        := "FFC83D"
    t.WarnHot     := "FFD35C"
    t.WarnPressed := "EDB327"
    t.WarnFg      := (HexLuma(t.Warn) > 0.55) ? "000000" : "FFFFFF"

    return t
}

TrySetDwmColorAttribute(hwnd, attr, hex) {
    try {
        color := ColorRef(hex)
        DllCall("dwmapi\DwmSetWindowAttribute", "ptr", hwnd, "int", attr, "uint*", color, "int", 4)
    }
}

; Windows 11: mörk ram, rundade hörn och titelrad i samma färg som fönstret
ApplyWindowTheme(guiObj, theme) {
    dark := (theme.Mode = "dark") ? 1 : 0
    hwnd := guiObj.Hwnd

    AllowDarkForHwnd(hwnd, dark)

    try DllCall("dwmapi\DwmSetWindowAttribute", "ptr", hwnd, "int", 20, "int*", dark, "int", 4)
    try DllCall("dwmapi\DwmSetWindowAttribute", "ptr", hwnd, "int", 33, "int*", 2, "int", 4)

    TrySetDwmColorAttribute(hwnd, 34, theme.WinBorder)
    TrySetDwmColorAttribute(hwnd, 35, theme.CaptionBg)
    TrySetDwmColorAttribute(hwnd, 36, theme.CaptionFg)
}

ApplyEditTheme(ctrl, theme, bg := "", fg := "") {
    if (bg = "")
        bg := theme.EditBg
    if (fg = "")
        fg := theme.Fg

    RegisterCtlTheme(ctrl, theme, bg, fg)

    isMulti := (GetCtrlStyle(ctrl.Hwnd) & 0x4) ? true : false
    dark := (theme.Mode = "dark")

    ; Flerradiga fält behöver Explorer-temat för mörka rullningslister,
    ; enradiga får den plattare CFD-ramen (samma som rullistorna)
    if isMulti
        themeName := dark ? "DarkMode_Explorer" : "Explorer"
    else
        themeName := dark ? "DarkMode_CFD" : "CFD"

    try DllCall("uxtheme\SetWindowTheme", "ptr", ctrl.Hwnd, "wstr", themeName, "ptr", 0)

    if isMulti
        try DllCall("user32\SendMessageW", "ptr", ctrl.Hwnd, "uint", 0x00D3, "ptr", 3, "ptr", (8 << 16) | 8)

    DllCall("InvalidateRect", "ptr", ctrl.Hwnd, "ptr", 0, "int", true)
    DllCall("UpdateWindow",   "ptr", ctrl.Hwnd)
}

AddSeparatorAt(guiObj, x, y, width, color) {
    guiObj.Add("Progress", "x" x " y" y " w" width " h1 c" color " Background" color, 100)
}

AddVerticalSeparatorAt(guiObj, x, y, height, color) {
    guiObj.Add("Progress", "x" x " y" y " w1 h" height " c" color " Background" color, 100)
}

; Den färgade listen överst i fönstren används inte längre i den nya designen
AddColorBarAt(guiObj, x, y, width, height, color) {
    return
}

RemoveListViewGridLines(ctrl) {
    static LVM_SETEXTENDEDLISTVIEWSTYLE := 0x1036
    static LVS_EX_GRIDLINES := 0x00000001

    DllCall("user32\SendMessageW"
        , "ptr", ctrl.Hwnd
        , "uint", LVM_SETEXTENDEDLISTVIEWSTYLE
        , "ptr", LVS_EX_GRIDLINES
        , "ptr", 0)
}

; rowH > 0 sätter radhöjden (via en tom bildlista)
ApplyListViewColors(ctrl, theme, rowH := 0) {
    bg := ColorRef(theme.ListBg)
    fg := ColorRef(theme.Fg)

    AllowDarkForHwnd(ctrl.Hwnd, theme.Mode = "dark")

    try DllCall("uxtheme\SetWindowTheme"
        , "ptr", ctrl.Hwnd
        , "wstr", (theme.Mode = "dark" ? "DarkMode_Explorer" : "Explorer")
        , "ptr", 0)

    RemoveListViewGridLines(ctrl)

    DllCall("user32\SendMessageW", "ptr", ctrl.Hwnd, "uint", 0x1001, "ptr", 0, "ptr", bg)
    DllCall("user32\SendMessageW", "ptr", ctrl.Hwnd, "uint", 0x1026, "ptr", 0, "ptr", bg)
    DllCall("user32\SendMessageW", "ptr", ctrl.Hwnd, "uint", 0x1024, "ptr", 0, "ptr", fg)

    if (rowH > 0) {
        try {
            hIL := DllCall("comctl32\ImageList_Create", "int", 1, "int", Round(rowH * A_ScreenDPI / 96), "uint", 0x20, "int", 1, "int", 1, "ptr")
            if hIL
                DllCall("user32\SendMessageW", "ptr", ctrl.Hwnd, "uint", 0x1003, "ptr", 1, "ptr", hIL)
        }
    }

    RegisterListViewHeaderTheme(ctrl, theme)
}

RegisterListViewHeaderTheme(ctrl, theme) {
    global gHeaderThemes

    hdr := DllCall("user32\SendMessageW", "ptr", ctrl.Hwnd, "uint", 0x101F, "ptr", 0, "ptr", 0, "ptr")
    if !hdr
        return

    if (theme.Mode = "dark") {
        gHeaderThemes[hdr] := theme
        AllowDarkForHwnd(hdr, true)
        try DllCall("uxtheme\SetWindowTheme", "ptr", hdr, "ptr", 0, "ptr", 0)
    } else {
        if gHeaderThemes.Has(hdr)
            gHeaderThemes.Delete(hdr)

        AllowDarkForHwnd(hdr, false)
        try DllCall("uxtheme\SetWindowTheme", "ptr", hdr, "wstr", "Explorer", "ptr", 0)
    }

    DllCall("InvalidateRect", "ptr", hdr, "ptr", 0, "int", true)
    DllCall("UpdateWindow", "ptr", hdr)
}

UnregisterListViewHeaderTheme(ctrl) {
    global gHeaderThemes

    if !IsObject(ctrl)
        return

    try {
        hdr := DllCall("user32\SendMessageW", "ptr", ctrl.Hwnd, "uint", 0x101F, "ptr", 0, "ptr", 0, "ptr")
        if (hdr && gHeaderThemes.Has(hdr))
            gHeaderThemes.Delete(hdr)
    }
}

Header_GetItemText(hHdr, itemIndex) {
    static HDM_GETITEMW := 0x120B
    static HDI_TEXT := 0x0002

    textBuf := Buffer(512 * 2, 0)

    if (A_PtrSize = 8) {
        hdi := Buffer(72, 0)
        NumPut("UInt", HDI_TEXT, hdi, 0)
        NumPut("Ptr", textBuf.Ptr, hdi, 8)
        NumPut("Int", 511, hdi, 24)
    } else {
        hdi := Buffer(48, 0)
        NumPut("UInt", HDI_TEXT, hdi, 0)
        NumPut("Ptr", textBuf.Ptr, hdi, 8)
        NumPut("Int", 511, hdi, 16)
    }

    ok := DllCall("user32\SendMessageW", "ptr", hHdr, "uint", HDM_GETITEMW, "ptr", itemIndex, "ptr", hdi.Ptr, "ptr")
    return ok ? StrGet(textBuf, "UTF-16") : ""
}

WM_NOTIFY_DARK_HEADERS(wParam, lParam, msg, hwnd) {
    global gHeaderThemes

    static NM_CUSTOMDRAW       := -12
    static CDDS_PREPAINT       := 0x00000001
    static CDDS_ITEM           := 0x00010000
    static CDDS_ITEMPREPAINT   := (CDDS_ITEM | CDDS_PREPAINT)
    static CDRF_NOTIFYITEMDRAW := 0x00000020
    static CDRF_SKIPDEFAULT    := 0x00000004

    static DT_LEFT             := 0x00000000
    static DT_VCENTER          := 0x00000004
    static DT_SINGLELINE       := 0x00000020
    static DT_NOPREFIX         := 0x00000800
    static DT_END_ELLIPSIS     := 0x00008000

    if !IsSet(gHeaderThemes)
        return

    hwndFrom := NumGet(lParam, 0, "ptr")
    if !gHeaderThemes.Has(hwndFrom)
        return

    code := NumGet(lParam, A_PtrSize * 2, "int")
    if (code != NM_CUSTOMDRAW)
        return

    offDrawStage := (A_PtrSize = 8) ? 24 : 12
    offHdc       := (A_PtrSize = 8) ? 32 : 16
    offRect      := (A_PtrSize = 8) ? 40 : 20
    offItemSpec  := (A_PtrSize = 8) ? 56 : 36

    drawStage := NumGet(lParam, offDrawStage, "UInt")

    if (drawStage = CDDS_PREPAINT)
        return CDRF_NOTIFYITEMDRAW

    if (drawStage = CDDS_ITEMPREPAINT) {
        theme := gHeaderThemes[hwndFrom]
        hdc := NumGet(lParam, offHdc, "ptr")

        left   := NumGet(lParam, offRect + 0,  "Int")
        top    := NumGet(lParam, offRect + 4,  "Int")
        right  := NumGet(lParam, offRect + 8,  "Int")
        bottom := NumGet(lParam, offRect + 12, "Int")

        itemIndex := NumGet(lParam, offItemSpec, "ptr")
        text := Header_GetItemText(hwndFrom, itemIndex)

        rc := MakeRect(left, top, right, bottom)
        hBrushBg := DllCall("gdi32\CreateSolidBrush", "UInt", ColorRef(theme.HeaderBg), "ptr")
        DllCall("user32\FillRect", "ptr", hdc, "ptr", rc.Ptr, "ptr", hBrushBg)
        DllCall("gdi32\DeleteObject", "ptr", hBrushBg)

        hPenAccent := DllCall("gdi32\CreatePen", "int", 0, "int", 1, "uint", ColorRef(theme.AccentLine), "ptr")
        oldPen := DllCall("gdi32\SelectObject", "ptr", hdc, "ptr", hPenAccent, "ptr")
        DllCall("gdi32\MoveToEx", "ptr", hdc, "int", left, "int", bottom - 1, "ptr", 0)
        DllCall("gdi32\LineTo",   "ptr", hdc, "int", right, "int", bottom - 1)
        DllCall("gdi32\SelectObject", "ptr", hdc, "ptr", oldPen, "ptr")
        DllCall("gdi32\DeleteObject", "ptr", hPenAccent)

        hPenLine := DllCall("gdi32\CreatePen", "int", 0, "int", 1, "uint", ColorRef(theme.Line), "ptr")
        oldPen := DllCall("gdi32\SelectObject", "ptr", hdc, "ptr", hPenLine, "ptr")
        DllCall("gdi32\MoveToEx", "ptr", hdc, "int", right - 1, "int", top, "ptr", 0)
        DllCall("gdi32\LineTo",   "ptr", hdc, "int", right - 1, "int", bottom)
        DllCall("gdi32\SelectObject", "ptr", hdc, "ptr", oldPen, "ptr")
        DllCall("gdi32\DeleteObject", "ptr", hPenLine)

        DllCall("gdi32\SetBkMode", "ptr", hdc, "int", 1)
        DllCall("gdi32\SetTextColor", "ptr", hdc, "UInt", ColorRef(theme.Fg))

        hFont := DllCall("user32\SendMessageW", "ptr", hwndFrom, "UInt", 0x0031, "ptr", 0, "ptr", 0, "ptr")
        oldFont := 0
        if hFont
            oldFont := DllCall("gdi32\SelectObject", "ptr", hdc, "ptr", hFont, "ptr")

        rcText := MakeRect(left + 8, top, right - 6, bottom)
        DllCall("user32\DrawTextW", "ptr", hdc, "wstr", text, "int", -1, "ptr", rcText.Ptr
            , "UInt", DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX | DT_END_ELLIPSIS)

        if oldFont
            DllCall("gdi32\SelectObject", "ptr", hdc, "ptr", oldFont, "ptr")

        return CDRF_SKIPDEFAULT
    }
}

;==================================================
; Owner-draw knappar
;==================================================
PruneDeadHwnds(mapObj) {
    dead := []

    for hwnd, _ in mapObj {
        if !DllCall("user32\IsWindow", "ptr", hwnd, "int")
            dead.Push(hwnd)
    }

    for _, hwnd in dead
        mapObj.Delete(hwnd)
}

InitOwnerDrawButtons() {
    global gBtnDrawInit, gBtnMeta, gCtlColors

    ; Rensa bara bort poster för fönster som inte längre finns, så att öppna
    ; dialoger (Kommando-skapare, Hjälp) behåller sina knappar.
    PruneDeadHwnds(gBtnMeta)
    PruneDeadHwnds(gCtlColors)

    if !gBtnDrawInit {
        OnMessage(0x002B, WM_DRAWITEM)
        gBtnDrawInit := true
    }
}

DarkButtonProxyClick(btnHwnd, callback, btnObj, info) {
    global gBtnMeta

    if (gBtnMeta.Has(btnHwnd) && gBtnMeta[btnHwnd].SoftDisabled)
        return

    callback(btnObj, info)
}

; kind: "std" (ram), "accent" (primär), "subtle" (ingen ram), "icon" (bara ikon),
;       "tab" (pill-flik), "toggle" (växel - skapas via AddToggle)
; icon: tecken ur ikonfonten (Segoe Fluent Icons), back: färgen på ytan bakom knappen
AddDarkButton(guiObj, opts, label, theme, callback, kind := "std", icon := "", back := "") {
    global gBtnMeta

    if (kind = "std" && RegExMatch(opts, "i)(^|\s)Default(\s|$)"))
        kind := "accent"

    btn := guiObj.Add("Button", opts, label)
    btn.OnEvent("Click", DarkButtonProxyClick.Bind(btn.Hwnd, callback))

    DllCall("uxtheme\SetWindowTheme", "ptr", btn.Hwnd, "ptr", 0, "ptr", 0)

    style := GetCtrlStyle(btn.Hwnd)
    style := (style & ~0xF) | 0xB
    SetCtrlStyle(btn.Hwnd, style)

    gBtnMeta[btn.Hwnd] := {
        Label: label,
        Theme: theme,
        BaseTheme: theme,
        SoftDisabled: false,
        Kind: kind,
        Icon: icon,
        Back: (back = "") ? theme.Bg : back,
        Selected: false,
        Checked: false
    }

    DllCall("InvalidateRect", "ptr", btn.Hwnd, "ptr", 0, "int", true)
    DllCall("UpdateWindow", "ptr", btn.Hwnd)

    return btn
}

SetDarkButtonLabel(btn, label) {
    global gBtnMeta

    if !IsObject(btn)
        return

    if gBtnMeta.Has(btn.Hwnd)
        gBtnMeta[btn.Hwnd].Label := label

    try btn.Text := label
    DllCall("InvalidateRect", "ptr", btn.Hwnd, "ptr", 0, "int", true)
    DllCall("UpdateWindow", "ptr", btn.Hwnd)
}

; Ritar alla egna knappar: bakgrund och former med GDI+ (kantutjämnade, rundade),
; text med GDI (ClearType). Allt ritas i en minnesbild och kopieras ut i ett svep.
WM_DRAWITEM(wParam, lParam, msg, hwnd) {
    global gBtnMeta, gHotBtn

    if !IsSet(gBtnMeta)
        return

    offHwndItem := (A_PtrSize = 8) ? 24 : 20
    offHDC      := offHwndItem + A_PtrSize
    offRect     := offHDC + A_PtrSize

    hwndItem := NumGet(lParam, offHwndItem, "ptr")
    if !gBtnMeta.Has(hwndItem)
        return

    meta  := gBtnMeta[hwndItem]
    t     := meta.Theme
    state := NumGet(lParam, 16, "UInt")
    hdc   := NumGet(lParam, offHDC, "ptr")

    left   := NumGet(lParam, offRect + 0,  "Int")
    top    := NumGet(lParam, offRect + 4,  "Int")
    w      := NumGet(lParam, offRect + 8,  "Int") - left
    h      := NumGet(lParam, offRect + 12, "Int") - top

    if (w <= 0 || h <= 0)
        return 1

    disabled := (meta.SoftDisabled || (state & 0x0004)) ? true : false
    pressed  := (!disabled && (state & 0x0001)) ? true : false
    hot      := (!disabled && IsSet(gHotBtn) && gHotBtn = hwndItem) ? true : false
    focused  := (!disabled && (state & 0x0010) && !(state & 0x0200)) ? true : false

    s := A_ScreenDPI / 96
    kind := meta.Kind
    back := meta.Back

    mdc := DllCall("gdi32\CreateCompatibleDC", "ptr", hdc, "ptr")
    hbm := DllCall("gdi32\CreateCompatibleBitmap", "ptr", hdc, "int", w, "int", h, "ptr")
    obm := DllCall("gdi32\SelectObject", "ptr", mdc, "ptr", hbm, "ptr")

    rcAll := MakeRect(0, 0, w, h)
    DllCall("user32\FillRect", "ptr", mdc, "ptr", rcAll.Ptr, "ptr", GetThemeBrush(back))

    InitGdip()
    g := 0
    DllCall("gdiplus\GdipCreateFromHDC", "ptr", mdc, "ptr*", &g)
    if g {
        DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 4)
        DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    }

    fg := disabled ? t.BtnFgDisabled : t.Fg
    textLeft := 0

    if (kind = "toggle") {
        tw := Round(38 * s)
        th := Round(20 * s)
        tx := Round(3 * s)
        ty := (h - th) // 2
        pad := Round(4 * s)
        knob := th - pad * 2

        if g {
            if focused
                GpFillRound(g, tx - 2, ty - 2, tw + 4, th + 4, (th + 4) / 2, t.Fg)

            if meta.Checked {
                GpFillRound(g, tx, ty, tw, th, th / 2, disabled ? t.BtnFgDisabled : (hot ? t.AccentHover : t.Accent))
                GpFillEllipse(g, tx + tw - pad - knob, ty + pad, knob, knob, t.AccentFg)
            } else {
                GpFillRound(g, tx, ty, tw, th, th / 2, disabled ? t.BtnFgDisabled : (hot ? t.Fg : t.FgDim))
                GpFillRound(g, tx + 1, ty + 1, tw - 2, th - 2, (th - 2) / 2, hot ? t.SubtleHot : back)
                GpFillEllipse(g, tx + pad, ty + pad, knob, knob, disabled ? t.BtnFgDisabled : (hot ? t.Fg : t.FgDim))
            }
        }

        textLeft := tx + tw + Round(9 * s)
    } else {
        fill := ""
        border := ""

        switch kind {
            case "accent":
                if disabled {
                    fill := t.BtnBgDisabled
                } else {
                    fill := pressed ? t.AccentPressed : (hot ? t.AccentHover : t.Accent)
                    fg := t.AccentFg
                }

            case "tab":
                if meta.Selected {
                    fill := pressed ? t.AccentPressed : (hot ? t.AccentHover : t.Accent)
                    fg := t.AccentFg
                } else {
                    fill := pressed ? t.SubtlePressed : (hot ? t.SubtleHot : "")
                    fg := hot ? t.Fg : t.FgDim
                }

            case "subtle", "icon":
                if !disabled {
                    fill := pressed ? t.SubtlePressed : (hot ? t.SubtleHot : "")
                    if (kind = "icon" && !hot)
                        fg := t.FgDim
                }

            case "warn":
                if !disabled {
                    fill := pressed ? t.WarnPressed : (hot ? t.WarnHot : t.Warn)
                    fg := t.WarnFg
                    border := ""
                }

            default:
                border := t.BtnBorder
                fill := disabled ? t.BtnBgDisabled : (pressed ? t.BtnBgPressed : (hot ? t.BtnBgHot : t.BtnBg))
        }

        r := (kind = "tab") ? (h / 2) : Round(5 * s)

        if g {
            inset := 0

            if focused {
                GpFillRound(g, 0, 0, w, h, r, t.Fg)
                inset := 2
                if (fill = "")
                    fill := back
                border := ""
            }

            if (border != "") {
                GpFillRound(g, 0, 0, w, h, r, border)
                GpFillRound(g, 1, 1, w - 2, h - 2, Max(r - 1, 0), fill)
            } else if (fill != "") {
                GpFillRound(g, inset, inset, w - inset * 2, h - inset * 2, Max(r - inset, 0), fill)
            }
        }
    }

    if g
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)

    ; ---- text / ikon ----
    DllCall("gdi32\SetBkMode", "ptr", mdc, "int", 1)
    DllCall("gdi32\SetTextColor", "ptr", mdc, "uint", ColorRef(fg))

    hFont := DllCall("user32\SendMessageW", "ptr", hwndItem, "uint", 0x0031, "ptr", 0, "ptr", 0, "ptr")
    oldFont := 0
    if hFont
        oldFont := DllCall("gdi32\SelectObject", "ptr", mdc, "ptr", hFont, "ptr")

    label := meta.Label
    icon := meta.HasOwnProp("Icon") ? meta.Icon : ""
    shift := (pressed && kind != "toggle") ? 1 : 0

    if (kind = "toggle") {
        rcText := MakeRect(textLeft, 0, w, h)
        DllCall("user32\DrawTextW", "ptr", mdc, "wstr", label, "int", -1, "ptr", rcText.Ptr, "uint", 0x8824)
    } else if (icon = "") {
        rcText := MakeRect(shift, shift, w + shift, h + shift)
        DllCall("user32\DrawTextW", "ptr", mdc, "wstr", label, "int", -1, "ptr", rcText.Ptr, "uint", 0x8825)
    } else {
        lw := 0
        if (label != "") {
            rcCalc := MakeRect(0, 0, w, h)
            DllCall("user32\DrawTextW", "ptr", mdc, "wstr", label, "int", -1, "ptr", rcCalc.Ptr, "uint", 0x0C20)
            lw := NumGet(rcCalc, 8, "Int")
        }

        iw := Round(18 * s)
        igap := (label = "") ? 0 : Round(7 * s)
        x0 := Max(0, (w - (iw + igap + lw)) // 2) + shift

        hIcon := GetIconFontHandle()
        if hIcon {
            prev := DllCall("gdi32\SelectObject", "ptr", mdc, "ptr", hIcon, "ptr")
            rcIcon := MakeRect(x0, shift + 1, x0 + iw, h + shift + 1)
            DllCall("user32\DrawTextW", "ptr", mdc, "wstr", icon, "int", -1, "ptr", rcIcon.Ptr, "uint", 0x0825)
            DllCall("gdi32\SelectObject", "ptr", mdc, "ptr", prev, "ptr")
        }

        if (label != "") {
            rcText := MakeRect(x0 + iw + igap, shift, w, h + shift)
            DllCall("user32\DrawTextW", "ptr", mdc, "wstr", label, "int", -1, "ptr", rcText.Ptr, "uint", 0x8824)
        }
    }

    if oldFont
        DllCall("gdi32\SelectObject", "ptr", mdc, "ptr", oldFont, "ptr")

    DllCall("gdi32\BitBlt", "ptr", hdc, "int", left, "int", top, "int", w, "int", h, "ptr", mdc, "int", 0, "int", 0, "uint", 0x00CC0020)

    DllCall("gdi32\SelectObject", "ptr", mdc, "ptr", obm, "ptr")
    DllCall("gdi32\DeleteObject", "ptr", hbm)
    DllCall("gdi32\DeleteDC", "ptr", mdc)

    return 1
}

MakeRect(left, top, right, bottom) {
    buf := Buffer(16, 0)
    NumPut("Int", left,   buf, 0)
    NumPut("Int", top,    buf, 4)
    NumPut("Int", right,  buf, 8)
    NumPut("Int", bottom, buf, 12)
    return buf
}

ColorRef(hex) {
    hex := StrReplace(hex, "#")
    r := ("0x" SubStr(hex, 1, 2)) + 0
    g := ("0x" SubStr(hex, 3, 2)) + 0
    b := ("0x" SubStr(hex, 5, 2)) + 0
    return (b << 16) | (g << 8) | r
}

GetCtrlStyle(hwnd) {
    if (A_PtrSize = 8)
        return DllCall("GetWindowLongPtr", "ptr", hwnd, "int", -16, "ptr")
    else
        return DllCall("GetWindowLong", "ptr", hwnd, "int", -16, "int")
}

SetCtrlStyle(hwnd, style) {
    if (A_PtrSize = 8)
        DllCall("SetWindowLongPtr", "ptr", hwnd, "int", -16, "ptr", style)
    else
        DllCall("SetWindowLong", "ptr", hwnd, "int", -16, "int", style)

    DllCall("SetWindowPos", "ptr", hwnd, "ptr", 0, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x27)
}

;==================================================
; Flikar (sparas i Snippets\tabs.txt)
;==================================================
; Flikarna lagras i Snippets\tabs.txt - inte i scriptet - så att de
; överlever uppdateringar/ny nedladdning av scriptet. Format per rad:
; Titel|Fil (Fil relativt Snippets-mappen eller en fullständig sökväg).
LoadTabsConfig() {
    global SnipTabs, SnipDir, TabsConfigFile, DefaultTabs

    if !InStr(FileExist(SnipDir), "D")
        DirCreate(SnipDir)

    ; äldre versioner bytte namn på sin flikfil till .gammal - återanvänd den om den finns
    if !FileExist(TabsConfigFile) {
        gammal := TabsConfigFile ".gammal"
        if FileExist(gammal)
            try FileCopy(gammal, TabsConfigFile, 1)
    }

    if !FileExist(TabsConfigFile) {
        out := "; Flikar: Titel|Filnamn (relativt Snippets-mappen eller full sökväg). Ändras enklast i snippet-redigeraren.`n"

        for _, tab in DefaultTabs
            out .= tab.Title "|" tab.File "`n"

        try {
            f := FileOpen(TabsConfigFile, "w", "UTF-8")
            f.Write(out)
            f.Close()
        }
    }

    tabs := []
    text := ""

    try text := FileRead(TabsConfigFile, "UTF-8")
    catch
        text := ""

    for _, rawLine in StrSplit(text, "`n", "`r") {
        line := Trim(rawLine)

        if (line = "" || SubStr(line, 1, 1) = ";")
            continue

        parts := StrSplit(line, "|")
        title := Trim(parts[1])

        if (title = "")
            continue

        file := (parts.Length >= 2) ? Trim(parts[2]) : ""
        if (file = "")
            file := MakeSafeFileName(title) ".txt"

        tabs.Push({Title: title, File: TabFilePathFromConfig(file), Items: []})
    }

    if (tabs.Length > 0)
        SnipTabs := tabs
}

TabFilePathFromConfig(file) {
    global SnipDir

    if (RegExMatch(file, "^[A-Za-z]:[\\/]") || SubStr(file, 1, 2) = "\\")
        return file

    return SnipDir "\" file
}

TabFileForConfig(path) {
    global SnipDir

    prefix := SnipDir "\"

    if (StrLen(path) > StrLen(prefix) && SubStr(path, 1, StrLen(prefix)) = prefix)
        return SubStr(path, StrLen(prefix) + 1)

    return path
}

SaveTabsConfig(tabs) {
    global TabsConfigFile

    out := "; Flikar: Titel|Filnamn (relativt Snippets-mappen eller full sökväg). Ändras enklast i snippet-redigeraren.`n"

    for _, tab in tabs
        out .= tab.Title "|" TabFileForConfig(tab.File) "`n"

    try {
        f := FileOpen(TabsConfigFile, "w", "UTF-8")
        f.Write(out)
        f.Close()
        return true
    } catch {
        return false
    }
}

MakeSafeFileName(name) {
    safe := RegExReplace(name, "[\\/:*?`"<>|]", "_")
    safe := Trim(safe, " .")

    return (safe = "") ? "Flik" : safe
}

;==================================================
; Globala variabler  ({{@datum}}, {{@användare}} m.fl.)
;==================================================
GetBuiltinGlobalDefs() {
    static defs := [
        {Name: "datum",       Desc: "Dagens datum (ÅÅÅÅ-MM-DD)",              Fmt: true},
        {Name: "tid",         Desc: "Klockslag (TT:MM)",                      Fmt: true},
        {Name: "datumtid",    Desc: "Datum och tid",                          Fmt: true},
        {Name: "tidsstämpel", Desc: "Tidsstämpel för filnamn",                Fmt: true},
        {Name: "år",          Desc: "Årtal (ÅÅÅÅ)",                           Fmt: false},
        {Name: "månad",       Desc: "Månad (MM)",                             Fmt: false},
        {Name: "dag",         Desc: "Dag i månaden (DD)",                     Fmt: false},
        {Name: "vecka",       Desc: "Veckonummer",                            Fmt: false},
        {Name: "veckodag",    Desc: "Veckodagens namn",                       Fmt: false},
        {Name: "användare",   Desc: "Inloggat Windows-användarnamn",          Fmt: false},
        {Name: "dator",       Desc: "Datornamn",                              Fmt: false},
        {Name: "domän",       Desc: "Användardomän",                          Fmt: false},
        {Name: "ip",          Desc: "Datorns första IP-adress",               Fmt: false},
        {Name: "urklipp",     Desc: "Textinnehållet i urklipp just nu",       Fmt: false}
    ]

    return defs
}

IsBuiltinGlobalName(name) {
    static names := ["datum", "tid", "datumtid", "tidsstämpel", "tidsstampel", "år", "ar", "månad", "manad"
        , "dag", "vecka", "veckodag", "användare", "anvandare", "dator", "domän", "doman", "ip", "urklipp"]

    lowered := StrLower(name)

    for _, n in names {
        if (n = lowered)
            return true
    }

    return false
}

GetBuiltinGlobalValue(name, fmt := "", &found := true) {
    found := true

    switch StrLower(name) {
        case "datum":
            return FormatTime(A_Now, (fmt != "") ? fmt : "yyyy-MM-dd")
        case "tid":
            return FormatTime(A_Now, (fmt != "") ? fmt : "HH:mm")
        case "datumtid":
            return FormatTime(A_Now, (fmt != "") ? fmt : "yyyy-MM-dd HH:mm")
        case "tidsstämpel", "tidsstampel":
            return FormatTime(A_Now, (fmt != "") ? fmt : "yyyyMMdd_HHmmss")
        case "år", "ar":
            return FormatTime(A_Now, "yyyy")
        case "månad", "manad":
            return FormatTime(A_Now, "MM")
        case "dag":
            return FormatTime(A_Now, "dd")
        case "vecka":
            return (SubStr(FormatTime(A_Now, "YWeek"), 5) + 0)
        case "veckodag":
            return FormatTime(A_Now, "dddd")
        case "användare", "anvandare":
            return A_UserName
        case "dator":
            return A_ComputerName
        case "domän", "doman":
            return EnvGet("USERDOMAIN")
        case "ip":
            return GetLocalIPv4()
        case "urklipp":
            try return A_Clipboard
            catch
                return ""
    }

    found := false
    return ""
}

GetLocalIPv4() {
    try {
        for nic in ComObjGet("winmgmts:").ExecQuery("SELECT IPAddress FROM Win32_NetworkAdapterConfiguration WHERE IPEnabled = TRUE") {
            ips := nic.IPAddress
            if !IsObject(ips)
                continue

            for ip in ips {
                if RegExMatch(ip, "^\d+\.\d+\.\d+\.\d+$") && !RegExMatch(ip, "^(169\.254\.|127\.)")
                    return ip
            }
        }
    }

    return ""
}

IsKnownGlobalName(name) {
    global gUserGlobals
    return (gUserGlobals.Has(name) || IsBuiltinGlobalName(name)) ? true : false
}

ResolveGlobalVariable(name, fmt, &found, depth := 0) {
    global gUserGlobals

    found := true

    if gUserGlobals.Has(name) {
        val := gUserGlobals[name]
        return (depth < 3) ? ExpandGlobalVariables(val, depth + 1) : val
    }

    return GetBuiltinGlobalValue(name, fmt, &found)
}

; Ersätter {{@namn}} och {{@namn:format}}. Okända globala variabler lämnas orörda.
ExpandGlobalVariables(text, depth := 0) {
    text := SanitizeForRegex(text)
    if !InStr(text, "{{@")
        return text

    out := ""
    pos := 1

    while pos2 := RegExMatch(text, "\{\{@([^{}|:]+)(?::([^{}|]*))?\}\}", &m, pos) {
        out .= SubStr(text, pos, pos2 - pos)

        found := false
        val := ResolveGlobalVariable(Trim(m[1]), m[2], &found, depth)

        if found
            out .= val
        else
            out .= m[0]

        pos := pos2 + StrLen(m[0])
    }

    out .= SubStr(text, pos)
    return out
}

EscapeGlobalValue(v) {
    v := StrReplace(v, "\", "\\")
    v := StrReplace(v, "`r`n", "\n")
    v := StrReplace(v, "`n", "\n")
    v := StrReplace(v, "`r", "\n")
    return v
}

UnescapeGlobalValue(v) {
    out := ""
    i := 1
    n := StrLen(v)

    while (i <= n) {
        ch := SubStr(v, i, 1)

        if (ch = "\" && i < n) {
            nx := SubStr(v, i + 1, 1)

            if (nx = "n")
                out .= "`n"
            else if (nx = "\")
                out .= "\"
            else
                out .= ch nx

            i += 2
        } else {
            out .= ch
            i += 1
        }
    }

    return out
}

LoadUserGlobals() {
    global gUserGlobals, GlobalsFile

    gUserGlobals := Map()
    gUserGlobals.CaseSense := "Off"

    if !FileExist(GlobalsFile)
        return

    text := ""

    try text := FileRead(GlobalsFile, "UTF-8")
    catch
        return

    for _, rawLine in StrSplit(text, "`n", "`r") {
        if (rawLine = "" || SubStr(rawLine, 1, 1) = ";")
            continue

        tabPos := InStr(rawLine, "`t")
        if !tabPos
            continue

        name := Trim(SubStr(rawLine, 1, tabPos - 1))
        if (name = "")
            continue

        gUserGlobals[name] := UnescapeGlobalValue(SubStr(rawLine, tabPos + 1))
    }
}

SaveUserGlobals() {
    global gUserGlobals, GlobalsFile

    out := "; Egna globala variabler: namn<TAB>värde  (\n = radbrytning)`n"

    for name, val in gUserGlobals
        out .= name "`t" EscapeGlobalValue(val) "`n"

    try {
        f := FileOpen(GlobalsFile, "w", "UTF-8")
        f.Write(out)
        f.Close()
    }
}

;==================================================
; Variabelminne (de 5 senaste värdena per textfält)
;==================================================
LoadVariableMemory() {
    global gVarMem, VarMemoryFile, VarMemoryMax

    gVarMem := Map()
    gVarMem.CaseSense := "Off"

    if !FileExist(VarMemoryFile)
        return

    text := ""

    try text := FileRead(VarMemoryFile, "UTF-8")
    catch
        return

    for _, rawLine in StrSplit(text, "`n", "`r") {
        if (rawLine = "")
            continue

        parts := StrSplit(rawLine, "`t")
        if (parts.Length < 2)
            continue

        name := parts[1]
        vals := []

        Loop parts.Length - 1 {
            v := parts[A_Index + 1]
            if (v != "" && vals.Length < VarMemoryMax)
                vals.Push(v)
        }

        if (name != "" && vals.Length > 0)
            gVarMem[name] := vals
    }
}

SaveVariableMemory() {
    global gVarMem, VarMemoryFile

    out := ""

    for name, vals in gVarMem {
        line := name

        for _, v in vals
            line .= "`t" v

        out .= line "`n"
    }

    try {
        f := FileOpen(VarMemoryFile, "w", "UTF-8")
        f.Write(out)
        f.Close()
    }
}

GetVarMemory(name) {
    global gVarMem
    return gVarMem.Has(name) ? gVarMem[name] : []
}

IsSecretVariableName(name) {
    return RegExMatch(name, "i)(lösen|losen|pass|pwd|secret|token|hemlig|nyckel|apikey|api_key)") ? true : false
}

RememberVariableValue(name, value) {
    global gVarMem, VarMemoryMax

    value := StrReplace(value, "`r", "")
    value := StrReplace(value, "`n", " ")
    value := Trim(StrReplace(value, "`t", " "))

    if (value = "" || name = "" || IsSecretVariableName(name))
        return

    vals := gVarMem.Has(name) ? gVarMem[name] : []
    newVals := [value]

    for _, v in vals {
        if (v !== value && newVals.Length < VarMemoryMax)
            newVals.Push(v)
    }

    gVarMem[name] := newVals
}

; Kallas när dialogen bekräftas. Bara vanliga textfält minns värden - aldrig lösenordsliknande namn.
RememberFormValues(values, specs) {
    global gSuppressVarMemory

    if gSuppressVarMemory
        return

    for _, spec in specs {
        if (spec.Kind = "text" && values.Has(spec.Name))
            RememberVariableValue(spec.Name, values[spec.Name])
    }
}

ClearVariableMemory() {
    global gVarMem
    gVarMem := Map()
    gVarMem.CaseSense := "Off"
    SaveVariableMemory()
}

;==================================================
; Små dialoger (mörkt tema)
;==================================================
; Frågar efter en textrad. Returnerar texten, eller "" om användaren avbryter (cancelled := true).
PromptText(owner, title, prompt, default := "", &cancelled := false) {
    cancelled := true

    InitOwnerDrawButtons()
    theme := GetCachedTheme()

    ownerOpt := IsObject(owner) ? " +Owner" owner.Hwnd : ""
    form := Gui("+AlwaysOnTop" ownerOpt, title)
    form.MarginX := 12
    form.MarginY := 12
    form.BackColor := theme.Bg
    form.SetFont("s10", UiFont)

    AddColorBarAt(form, 0, 0, 380, 4, theme.AccentTop)

    form.Add("Text", "xm ym+6 w356 c" theme.Fg " BackgroundTrans", prompt)

    edt := form.Add("Edit", "xm w356 h24", default)
    ApplyEditTheme(edt, theme)

    state := {Done: false, Value: ""}

    okBtn := AddDarkButton(form, "xm y+12 w90 h26", "OK", theme, PromptTextOk.Bind(state, edt, form))
    AddDarkButton(form, "x+8 yp w90 h26", "Avbryt", theme, PromptTextCancel.Bind(state, form))

    ; Dold standardknapp så att Enter fungerar
    hid := form.Add("Button", "Default x-60 y-60 w1 h1", "")
    hid.OnEvent("Click", PromptTextOk.Bind(state, edt, form))

    form.OnEvent("Close", PromptTextCancel.Bind(state, form))
    form.OnEvent("Escape", PromptTextCancel.Bind(state, form))

    if IsObject(owner)
        try owner.Opt("+Disabled")

    form.Show("AutoSize Center")
    ApplyWindowTheme(form, theme)

    try edt.Focus()
    try DllCall("user32\SendMessageW", "ptr", edt.Hwnd, "uint", 0x00B1, "ptr", 0, "ptr", -1)

    hwnd := form.Hwnd
    WinWaitClose("ahk_id " hwnd)

    if IsObject(owner) {
        try owner.Opt("-Disabled")
        try WinActivate("ahk_id " owner.Hwnd)
    }

    if !state.Done
        return ""

    cancelled := false
    return state.Value
}

PromptTextOk(state, edt, form, *) {
    state.Value := Trim(edt.Value)
    state.Done := true
    try form.Destroy()
}

PromptTextCancel(state, form, *) {
    state.Done := false
    try form.Destroy()
}

;==================================================
; Variabelguide - skapar syntax för alla variabeltyper
;==================================================
; kind: 1 textfält, 2 dropdown, 3 radioknappar, 4 kryssrutor, 5 upprepa-block, 6 global variabel
; Returnerar färdig text att infoga, eller "" om användaren avbryter.
; kind: 1 textfält, 2 dropdown, 3 radioknappar, 4 kryssrutor, 6 global variabel
; Dialogen visar bara de fält som typen behöver. preset (valfritt) fyller i fälten
; när en befintlig variabel ändras: {Name, Def, Opts: [..], GlobalName, Fmt}
; Returnerar färdig text att infoga, eller "" om användaren avbryter.
ShowVariableWizard(owner, initialKind := 1, selectedText := "", preset := 0) {
    global gUserGlobals, UiFont, MonoFont

    kind := initialKind

    if (kind = 5)
        return "[[REPEAT]]`n" ((selectedText != "") ? selectedText : "{{namn}}") "`n[[/REPEAT]]"

    InitOwnerDrawButtons()
    theme := GetCachedTheme()
    fg := theme.Fg
    dim := theme.FgDim
    isEdit := IsObject(preset)

    names := ["textfält", "rullista", "radioknappar", "kryssrutor", "upprepa-block", "global variabel"]
    hints := [
        "Ett vanligt textfält. De senaste värdena sparas och kan väljas nästa gång.",
        "Ett val bland fasta alternativ. Skriv ett alternativ per rad.",
        "Ett val bland fasta alternativ. Skriv ett alternativ per rad.",
        "Flera val. Det som kryssas i läggs in i den ordning det kryssas.",
        "",
        "Fylls i automatiskt när snippeten körs - ingen fråga visas."
    ]

    M := 16
    labW := 124
    x2 := M + labW + 8
    inW := 376
    fullW := labW + 8 + inW
    rowH := 26

    form := Gui("+AlwaysOnTop +Owner" owner.Hwnd, (isEdit ? "Ändra " : "Infoga ") names[kind])
    form.MarginX := M
    form.MarginY := M
    form.BackColor := theme.Bg
    form.SetFont("s10 c" fg, UiFont)

    st := {
        Form: form, KindNum: kind, KindDdl: 0, Name: 0, Def: 0, Opts: 0
        , Glob: 0, Fmt: 0, Prev: 0, GlobalNames: [], GlobalFmt: []
        , Sel: selectedText, Result: "", Done: false
    }

    y := M
    form.Add("Text", "x" M " y" y " w" fullW " h22 c" dim " BackgroundTrans", hints[kind])
    y += 32

    if (kind = 2 || kind = 3) {
        form.Add("Text", "x" M " y" y " w" labW " h" rowH " 0x200 c" fg " BackgroundTrans", "Visa som")
        st.KindDdl := form.Add("DropDownList", "x" x2 " y" y " w" inW " Choose" (kind - 1), ["Rullista (dropdown)", "Radioknappar"])
        ApplyDropDownTheme(st.KindDdl, theme)
        y += rowH + 8
    }

    if (kind <= 3) {
        form.Add("Text", "x" M " y" y " w" labW " h" rowH " 0x200 c" fg " BackgroundTrans", "Namn")
        st.Name := form.Add("Edit", "x" x2 " y" y " w" inW " h" rowH)
        ApplyEditTheme(st.Name, theme)
        y += rowH + 8
    }

    if (kind >= 2 && kind <= 4) {
        form.Add("Text", "x" M " y" y " w" labW " h40 c" fg " BackgroundTrans", "Alternativ`n(ett per rad)")
        st.Opts := form.Add("Edit", "x" x2 " y" y " w" inW " h132 Multi VScroll WantReturn")
        ApplyEditTheme(st.Opts, theme)
        y += 140
    }

    if (kind <= 3) {
        form.Add("Text", "x" M " y" y " w" labW " h" rowH " 0x200 c" fg " BackgroundTrans", "Standardvärde")
        st.Def := form.Add("Edit", "x" x2 " y" y " w" inW " h" rowH)
        ApplyEditTheme(st.Def, theme)
        y += rowH + 8
    }

    if (kind = 6) {
        globalItems := []

        for _, d in GetBuiltinGlobalDefs() {
            st.GlobalNames.Push(d.Name)
            st.GlobalFmt.Push(d.Fmt)
            globalItems.Push("@" d.Name "   -   " d.Desc)
        }

        for gname, _ in gUserGlobals {
            st.GlobalNames.Push(gname)
            st.GlobalFmt.Push(false)
            globalItems.Push("@" gname "   -   (egen)")
        }

        form.Add("Text", "x" M " y" y " w" labW " h" rowH " 0x200 c" fg " BackgroundTrans", "Variabel")
        st.Glob := form.Add("DropDownList", "x" x2 " y" y " w" inW " r12 Choose1", globalItems)
        ApplyDropDownTheme(st.Glob, theme)
        y += rowH + 8

        form.Add("Text", "x" M " y" y " w" labW " h" rowH " 0x200 c" fg " BackgroundTrans", "Datumformat")
        st.Fmt := form.Add("Edit", "x" x2 " y" y " w" inW " h" rowH)
        ApplyEditTheme(st.Fmt, theme)
        try DllCall("user32\SendMessageW", "ptr", st.Fmt.Hwnd, "uint", 0x1501, "ptr", 1, "wstr", "valfritt, t.ex. yyyyMMdd eller HH:mm:ss")
        y += rowH + 8
    }

    y += 6
    form.Add("Text", "x" M " y" y " w" fullW " h20 0x200 c" dim " BackgroundTrans", "Så här ser det ut i snippeten")
    y += 24

    form.SetFont("s10", MonoFont)
    st.Prev := form.Add("Edit", "x" M " y" y " w" fullW " h48 ReadOnly Multi -E0x200")
    form.SetFont("s10", UiFont)
    ApplyEditTheme(st.Prev, theme, theme.ListBg, fg)
    y += 48 + 16

    AddDarkButton(form, "x" M " y" y " w116 h30", isEdit ? "Spara" : "Infoga", theme, WizardOk.Bind(st), "accent")
    AddDarkButton(form, "x" (M + 124) " y" y " w96 h30", "Avbryt", theme, WizardCancel.Bind(st))

    ; Dold standardknapp så att Enter fungerar (inte i flerradsfältet)
    hid := form.Add("Button", "Default x-60 y-60 w1 h1", "")
    hid.OnEvent("Click", WizardOk.Bind(st))

    ; ---- fyll i befintliga värden ----
    if isEdit {
        if (IsObject(st.Name) && preset.HasOwnProp("Name"))
            st.Name.Value := preset.Name

        if (IsObject(st.Def) && preset.HasOwnProp("Def"))
            st.Def.Value := preset.Def

        if (IsObject(st.Opts) && preset.HasOwnProp("Opts")) {
            optText := ""
            for i, o in preset.Opts
                optText .= (i = 1 ? "" : "`r`n") o
            st.Opts.Value := optText
        }

        if (IsObject(st.Glob) && preset.HasOwnProp("GlobalName")) {
            for i, gn in st.GlobalNames {
                if (StrLower(gn) = StrLower(preset.GlobalName)) {
                    st.Glob.Choose(i)
                    break
                }
            }

            if preset.HasOwnProp("Fmt")
                st.Fmt.Value := preset.Fmt
        }
    }

    for _, c in [st.KindDdl, st.Name, st.Def, st.Opts, st.Glob, st.Fmt] {
        if IsObject(c)
            c.OnEvent("Change", WizardUpdate.Bind(st))
    }

    form.OnEvent("Close", WizardCancel.Bind(st))
    form.OnEvent("Escape", WizardCancel.Bind(st))

    WizardUpdate(st)

    try owner.Opt("+Disabled")

    form.Show("AutoSize Center")
    ApplyWindowTheme(form, theme)

    if IsObject(st.Name) {
        try st.Name.Focus()
    } else if IsObject(st.Opts) {
        try st.Opts.Focus()
    }

    hwnd := form.Hwnd
    WinWaitClose("ahk_id " hwnd)

    try owner.Opt("-Disabled")
    try WinActivate("ahk_id " owner.Hwnd)

    return st.Done ? st.Result : ""
}

WizardCleanToken(s) {
    s := RegExReplace(s, "[{}|\r\n\t]", "")
    s := Trim(s)

    while (SubStr(s, 1, 1) = "@")
        s := LTrim(SubStr(s, 2))

    return s
}

WizardGetOptions(text) {
    opts := []

    for _, line in StrSplit(StrReplace(text, "`r", ""), "`n") {
        opt := RegExReplace(line, "[,|{}\[\]]", "")
        opt := Trim(opt)

        if (opt != "")
            opts.Push(opt)
    }

    return opts
}

WizardJoinOptions(opts) {
    out := ""

    for i, o in opts
        out .= (i = 1 ? "" : ", ") o

    return out
}

WizardBuild(st) {
    kind := WizardKind(st)
    name := IsObject(st.Name) ? WizardCleanToken(st.Name.Value) : ""
    def := IsObject(st.Def) ? WizardCleanToken(st.Def.Value) : ""
    opts := IsObject(st.Opts) ? WizardGetOptions(st.Opts.Value) : []

    switch kind {
        case 1:
            if (name = "")
                return {Ok: false, Text: "", Error: "Ange ett namn på variabeln."}

            txt := "{{" name
            if (def != "")
                txt .= "|default=" def
            txt .= "}}"
            return {Ok: true, Text: txt, Error: ""}

        case 2, 3:
            if (name = "")
                return {Ok: false, Text: "", Error: "Ange ett namn på variabeln."}

            if (opts.Length < 2)
                return {Ok: false, Text: "", Error: "Ange minst två alternativ (ett per rad)."}

            defOk := ""
            if (def != "") {
                for _, o in opts {
                    if (StrLower(o) = StrLower(def)) {
                        defOk := o
                        break
                    }
                }

                if (defOk = "")
                    return {Ok: false, Text: "", Error: "Standardvärdet måste vara ett av alternativen."}
            }

            typePrefix := (kind = 2) ? "dropdown:" : "radio:"
            txt := "{{" . name . "|" . typePrefix . WizardJoinOptions(opts)
            if (defOk != "")
                txt .= "|default=" defOk
            txt .= "}}"
            return {Ok: true, Text: txt, Error: ""}

        case 4:
            if (opts.Length < 2)
                return {Ok: false, Text: "", Error: "Ange minst två alternativ (ett per rad)."}

            return {Ok: true, Text: "[[" WizardJoinOptions(opts) "]]", Error: ""}

        case 5:
            inner := (st.Sel != "") ? st.Sel : "{{namn}}"
            return {Ok: true, Text: "[[REPEAT]]`n" inner "`n[[/REPEAT]]", Error: ""}

        case 6:
            idx := st.Glob.Value
            if (idx < 1 || idx > st.GlobalNames.Length)
                return {Ok: false, Text: "", Error: "Välj en global variabel."}

            fmt := WizardCleanToken(st.Fmt.Value)
            txt := "{{@" st.GlobalNames[idx]
            if (fmt != "" && st.GlobalFmt[idx])
                txt .= ":" fmt
            txt .= "}}"
            return {Ok: true, Text: txt, Error: ""}
    }

    return {Ok: false, Text: "", Error: ""}
}

WizardUpdate(st, *) {
    if (WizardKind(st) = 6 && IsObject(st.Fmt)) {
        idx := st.Glob.Value
        st.Fmt.Enabled := (idx >= 1 && idx <= st.GlobalFmt.Length) ? st.GlobalFmt[idx] : false
    }

    res := WizardBuild(st)
    st.Prev.Value := res.Ok ? StrReplace(res.Text, "`n", "`r`n") : res.Error
}

WizardOk(st, *) {
    res := WizardBuild(st)

    if !res.Ok {
        MsgBox(res.Error, "Infoga variabel", "Icon! Owner" st.Form.Hwnd)
        return
    }

    st.Result := res.Text
    st.Done := true
    try st.Form.Destroy()
}

WizardCancel(st, *) {
    st.Done := false
    try st.Form.Destroy()
}

;==================================================
; Dialog: Globala variabler
;==================================================
ShowGlobalVarsDialog(owner := 0) {
    InitOwnerDrawButtons()
    theme := GetCachedTheme()
    fg := theme.Fg

    winW := 820
    winH := 580
    margin := 12
    leftW := 390
    rightX := margin + leftW + 16
    rightW := winW - margin - rightX

    ownerOpt := IsObject(owner) ? " +Owner" owner.Hwnd : ""
    form := Gui("+AlwaysOnTop" ownerOpt, "Globala variabler")
    form.MarginX := margin
    form.MarginY := margin
    form.BackColor := theme.Bg
    form.SetFont("s10", UiFont)

    AddColorBarAt(form, 0, 0, winW, 4, theme.AccentTop)

    st := {Form: form, Current: ""}

    form.Add("Text", "x" margin " y12 w" leftW " h20 0x200 c" fg " BackgroundTrans", "Egna globala variabler")
    st.Lv := form.Add("ListView", "x" margin " y36 w" leftW " h200 -Multi -Hdr -E0x200 LV0x10000", ["Namn", "Värde"])
    ApplyListViewColors(st.Lv, theme)

    form.Add("Text", "x" margin " y246 w60 h24 0x200 c" fg " BackgroundTrans", "Namn")
    st.Name := form.Add("Edit", "x" (margin + 64) " y246 w" (leftW - 64) " h24")
    ApplyEditTheme(st.Name, theme)

    form.Add("Text", "x" margin " y278 w60 h24 0x200 c" fg " BackgroundTrans", "Värde")
    st.Val := form.Add("Edit", "x" (margin + 64) " y278 w" (leftW - 64) " h120 Multi VScroll")
    ApplyEditTheme(st.Val, theme)

    form.Add("Text", "x" margin " y406 w" leftW " h54 c" theme.FgDim " BackgroundTrans"
        , "Används som {{@namn}} i snippets. Värdet kan ha flera rader och innehålla andra globala variabler, t.ex. {{@datum}}.")

    AddDarkButton(form, "x" margin " y468 w100 h26", "Spara", theme, GlobalsDlgSave.Bind(st))
    AddDarkButton(form, "x" (margin + 106) " y468 w80 h26", "Ny", theme, GlobalsDlgNew.Bind(st))
    AddDarkButton(form, "x" (margin + 192) " y468 w100 h26", "Ta bort", theme, GlobalsDlgDelete.Bind(st))

    form.Add("Text", "x" rightX " y12 w" rightW " h20 0x200 c" fg " BackgroundTrans", "Inbyggda variabler (kan inte ändras)")
    lv2 := form.Add("ListView", "x" rightX " y36 w" rightW " h424 -Multi -Hdr -E0x200 LV0x10000", ["Variabel", "Beskrivning", "Just nu"])
    ApplyListViewColors(lv2, theme)

    for _, d in GetBuiltinGlobalDefs() {
        found := true
        ex := GetBuiltinGlobalValue(d.Name, "", &found)
        ex := StrReplace(StrReplace(ex, "`r", ""), "`n", " ")

        if (StrLen(ex) > 24)
            ex := SubStr(ex, 1, 21) "..."

        lv2.Add("", "{{@" d.Name "}}", d.Desc, ex)
    }

    lv2.ModifyCol(1, 105)
    lv2.ModifyCol(2, 170)
    lv2.ModifyCol(3, 85)

    form.Add("Text", "x" rightX " y464 w" rightW " h38 c" theme.FgDim " BackgroundTrans"
        , "Datum/tid kan ha eget format: {{@datum:yyyyMMdd}} eller {{@tid:HH:mm:ss}}.")

    AddDarkButton(form, "x" margin " y" (winH - 44) " w180 h26", "Rensa variabelminne", theme, GlobalsDlgClearMemory.Bind(st))
    AddDarkButton(form, "x" (winW - margin - 100) " y" (winH - 44) " w100 h26", "Stäng", theme, GlobalsDlgClose.Bind(st))

    st.Lv.OnEvent("ItemSelect", GlobalsDlgSelect.Bind(st))
    form.OnEvent("Close", GlobalsDlgClose.Bind(st))
    form.OnEvent("Escape", GlobalsDlgClose.Bind(st))

    GlobalsDlgRefresh(st)

    if IsObject(owner)
        try owner.Opt("+Disabled")

    form.Show("w" winW " h" winH " Center")
    ApplyWindowTheme(form, theme)

    hwnd := form.Hwnd
    WinWaitClose("ahk_id " hwnd)

    if IsObject(owner) {
        try owner.Opt("-Disabled")
        try WinActivate("ahk_id " owner.Hwnd)
    }
}

GlobalsDlgRefresh(st, selectName := "") {
    global gUserGlobals

    st.Lv.Delete()
    selRow := 0

    for name, val in gUserGlobals {
        prev := StrReplace(StrReplace(val, "`r", ""), "`n", " | ")

        if (StrLen(prev) > 60)
            prev := SubStr(prev, 1, 57) "..."

        st.Lv.Add("", name, prev)

        if (selectName != "" && name = selectName)
            selRow := st.Lv.GetCount()
    }

    st.Lv.ModifyCol(1, 120)
    st.Lv.ModifyCol(2, 230)

    if (selRow > 0)
        st.Lv.Modify(selRow, "Select Focus Vis")
}

GlobalsDlgSelect(st, ctrl, item, selected) {
    global gUserGlobals

    if (!selected || item < 1)
        return

    name := st.Lv.GetText(item, 1)

    if !gUserGlobals.Has(name)
        return

    st.Current := name
    st.Name.Value := name
    st.Val.Value := StrReplace(gUserGlobals[name], "`n", "`r`n")
}

GlobalsDlgSave(st, *) {
    global gUserGlobals

    name := Trim(st.Name.Value)

    if !RegExMatch(name, "^[^\s{}|:@]+$") {
        MsgBox("Namnet får inte vara tomt eller innehålla mellanslag eller tecknen { } | : @", "Globala variabler", "Icon! Owner" st.Form.Hwnd)
        return
    }

    if IsBuiltinGlobalName(name) {
        MsgBox("'" name "' är en inbyggd variabel och kan inte ersättas. Välj ett annat namn.", "Globala variabler", "Icon! Owner" st.Form.Hwnd)
        return
    }

    val := StrReplace(st.Val.Value, "`r`n", "`n")

    if (st.Current != "" && st.Current != name && gUserGlobals.Has(st.Current))
        gUserGlobals.Delete(st.Current)

    gUserGlobals[name] := val
    SaveUserGlobals()

    st.Current := name
    GlobalsDlgRefresh(st, name)
}

GlobalsDlgNew(st, *) {
    st.Current := ""
    st.Name.Value := ""
    st.Val.Value := ""

    try st.Lv.Modify(0, "-Select")
    try st.Name.Focus()
}

GlobalsDlgDelete(st, *) {
    global gUserGlobals

    if (st.Current = "" || !gUserGlobals.Has(st.Current)) {
        MsgBox("Välj en variabel i listan först.", "Globala variabler", "Owner" st.Form.Hwnd)
        return
    }

    if (MsgBox("Ta bort den globala variabeln '" st.Current "'?", "Globala variabler", "YN Icon? Owner" st.Form.Hwnd) != "Yes")
        return

    gUserGlobals.Delete(st.Current)
    SaveUserGlobals()

    st.Current := ""
    st.Name.Value := ""
    st.Val.Value := ""
    GlobalsDlgRefresh(st)
}

GlobalsDlgClearMemory(st, *) {
    if (MsgBox("Rensa alla sparade senaste värden för textfält?", "Variabelminne", "YN Icon? Owner" st.Form.Hwnd) != "Yes")
        return

    ClearVariableMemory()
    MsgBox("Variabelminnet är rensat.", "Variabelminne", "Iconi Owner" st.Form.Hwnd)
}

GlobalsDlgClose(st, *) {
    try st.Form.Destroy()
}

;==================================================
; Snippet-redigerare
;==================================================
; Ctrl+S sparar när redigeraren är aktiv
#HotIf IsObject(gEd) && WinActive("ahk_id " gEd.Gui.Hwnd)
^s::EdSaveAll()
^f::EdFocusSearch()
#HotIf

ShowSnippetEditor(tabIdx := 0) {
    global gEd, SnipTabs, gSelectedTab

    if IsObject(gEd) {
        try gEd.Gui.Show()
        try WinActivate("ahk_id " gEd.Gui.Hwnd)

        if (tabIdx >= 1 && tabIdx <= gEd.Tabs.Length && tabIdx != gEd.TabIdx)
            EdSwitchTab(tabIdx)

        return
    }

    if (tabIdx < 1 || tabIdx > SnipTabs.Length)
        tabIdx := (gSelectedTab >= 1 && gSelectedTab <= SnipTabs.Length) ? gSelectedTab : 1

    BuildSnippetEditor(tabIdx)
}

BuildSnippetEditor(tabIdx) {
    global gEd, SnipTabs, UiFont, MonoFont

    InitOwnerDrawButtons()
    theme := GetCachedTheme()
    fg := theme.Fg
    dim := theme.FgDim

    winW := 1100
    winH := 726
    margin := 16
    btnH := 28
    leftW := 380
    rightX := margin + leftW + 16
    rightW := winW - margin - rightX

    g := Gui("+AlwaysOnTop -Resize", "Snippet-redigerare")
    g.MarginX := margin
    g.MarginY := margin
    g.BackColor := theme.Bg
    g.SetFont("s10 c" fg, UiFont)

    ed := {
        Gui: g, Tabs: [], TabIdx: 0, TabsDirty: false, Busy: false, Loading: false
        , Rows: [], SelU: 0, SelC: 0, GroupMap: [0], InsBtns: []
    }

    for _, t in SnipTabs
        ed.Tabs.Push({Title: t.Title, File: t.File, Loaded: false, Dirty: false, Header: "", Units: []})

    ; ---- Flikrad ----
    topY := 14
    g.Add("Text", "x" margin " y" topY " w34 h" btnH " 0x200 c" dim " BackgroundTrans", "Flik")
    ed.TabDdl := g.Add("DropDownList", "x54 y" (topY + 1) " w240 r14")
    ApplyDropDownTheme(ed.TabDdl, theme)
    ed.TabDdl.OnEvent("Change", EdTabDdlChanged)

    AddDarkButton(g, "x304 y" topY " w92 h" btnH, "Ny flik", theme, EdNewTabClicked, "std", Chr(0xE710))
    AddDarkButton(g, "x402 y" topY " w92 h" btnH, "Byt namn", theme, EdRenameTabClicked)
    AddDarkButton(g, "x500 y" topY " w104 h" btnH, "Ta bort flik", theme, EdDeleteTabClicked)
    AddDarkButton(g, "x614 y" topY " w34 h" btnH, "◀", theme, EdMoveTabClicked.Bind(-1))
    AddDarkButton(g, "x652 y" topY " w34 h" btnH, "▶", theme, EdMoveTabClicked.Bind(1))
    AddDarkButton(g, "x" (winW - margin - 176) " y" topY " w176 h" btnH, "Globala variabler...", theme, EdGlobalsClicked)

    AddSeparatorAt(g, margin, 54, winW - margin * 2, theme.Line)

    ; ---- Vänster: lista ----
    ed.Filter := ""
    ed.Search := g.Add("Edit", "x" margin " y62 w" leftW " h26")
    ApplyEditTheme(ed.Search, theme)
    try DllCall("user32\SendMessageW", "ptr", ed.Search.Hwnd, "uint", 0x1501, "ptr", 1, "wstr", "Sök i alla flikar (titel och text) - Ctrl+F")
    ed.Search.OnEvent("Change", EdSearchChanged)

    ed.Lv := g.Add("ListView", "x" margin " y96 w" leftW " h488 -Multi -Hdr -E0x200 LV0x10000", ["Titel"])
    ed.Lv.OnEvent("ItemSelect", EdListSelect)
    ApplyListViewColors(ed.Lv, theme, 21)

    bw := 92
    b1 := margin
    b2 := b1 + bw + 4
    b3 := b2 + bw + 4
    b4 := b3 + bw + 4

    AddDarkButton(g, "x" b1 " y592 w" bw " h" btnH, "+ Snippet", theme, EdAddSnippetClicked)
    AddDarkButton(g, "x" b2 " y592 w" bw " h" btnH, "+ Grupp", theme, EdAddGroupClicked)
    ed.BtnDup := AddDarkButton(g, "x" b3 " y592 w" bw " h" btnH, "Duplicera", theme, EdDuplicateClicked)
    ed.BtnDel := AddDarkButton(g, "x" b4 " y592 w" bw " h" btnH, "Ta bort", theme, EdDeleteClicked)
    ed.BtnUp := AddDarkButton(g, "x" b1 " y626 w" bw " h" btnH, "▲ Upp", theme, EdMoveClicked.Bind(-1))
    ed.BtnDown := AddDarkButton(g, "x" b2 " y626 w" bw " h" btnH, "▼ Ner", theme, EdMoveClicked.Bind(1))
    ed.BtnSort := AddDarkButton(g, "x" b3 " y626 w" (bw * 2 + 4) " h" btnH, "Sortera A–Ö", theme, EdSortClicked)

    ; ---- Höger: redigering ----
    g.Add("Text", "x" rightX " y64 w" rightW " h20 0x200 c" dim " BackgroundTrans", "Titel")
    ed.Title := g.Add("Edit", "x" rightX " y86 w" rightW " h26")
    ApplyEditTheme(ed.Title, theme)
    ed.Title.OnEvent("Change", EdTitleChanged)

    g.Add("Text", "x" rightX " y120 w" rightW " h20 0x200 c" dim " BackgroundTrans", "Grupp (flytta snippeten genom att välja en annan grupp)")
    ed.GroupDdl := g.Add("DropDownList", "x" rightX " y142 w340 r12")
    ApplyDropDownTheme(ed.GroupDdl, theme)
    ed.GroupDdl.OnEvent("Change", EdGroupChanged)

    g.Add("Text", "x" rightX " y176 w" rightW " h20 0x200 c" dim " BackgroundTrans", "Text som skickas")
    g.SetFont("s10", MonoFont)
    ed.Body := g.Add("Edit", "x" rightX " y198 w" rightW " h230 Multi -Wrap HScroll VScroll -E0x200")
    g.SetFont("s10", UiFont)
    ApplyEditTheme(ed.Body, theme, theme.ListBg, fg)
    ed.Body.OnEvent("Change", EdBodyChanged)

    insY := 436
    g.Add("Text", "x" rightX " y" insY " w44 h" btnH " 0x200 c" dim " BackgroundTrans", "Infoga")

    insDefs := [["Textfält", 76, 1], ["Dropdown", 84, 2], ["Radioval", 78, 3], ["Kryssrutor", 84, 4]
        , ["Upprepa", 76, 5], ["Global", 66, 6], ["{Tab}", 58, "{Tab}"], ["{Enter}", 66, "{Enter}"]]
    ix := rightX + 46

    for i, d in insDefs {
        if (i = 7)
            ix += 8

        ed.InsBtns.Push(AddDarkButton(g, "x" ix " y" insY " w" d[2] " h" btnH, d[1], theme, EdInsertVariableClicked.Bind(d[3])))
        ix += d[2] + 4
    }

    g.SetFont("s10 w600", UiFont)
    g.Add("Text", "x" rightX " y472 w" rightW " h20 0x200 c" fg " BackgroundTrans", "Variabler i snippeten")
    g.SetFont("s10 w400", UiFont)

    ed.VarItems := []
    ed.VarLv := g.Add("ListView", "x" rightX " y496 w" rightW " h122 -Multi -Hdr -E0x200 LV0x10000", ["Variabel", "Typ", "Innehåll"])
    ApplyListViewColors(ed.VarLv, theme, 20)
    ed.VarLv.ModifyCol(1, 170)
    ed.VarLv.ModifyCol(2, 110)
    ed.VarLv.ModifyCol(3, rightW - 170 - 110 - 26)
    ed.VarLv.OnEvent("DoubleClick", EdVarListDoubleClick)

    ed.BtnTest := AddDarkButton(g, "x" rightX " y626 w142 h" btnH, "Testa snippet", theme, EdTestClicked, "std", Chr(0xE768))
    ed.BtnEditVar := AddDarkButton(g, "x" (rightX + 150) " y626 w156 h" btnH, "Ändra variabel", theme, EdEditVarClicked, "std", Chr(0xE70F))
    g.SetFont("s9", UiFont)
    ed.VarHint := g.Add("Text", "x" (rightX + 318) " y624 w" (rightW - 318) " h34 c" dim " BackgroundTrans", "")
    g.SetFont("s10", UiFont)

    ; ---- Nederkant ----
    AddSeparatorAt(g, margin, 668, winW - margin * 2, theme.Line)
    AddDarkButton(g, "x" margin " y680 w190 h30", "Spara allt (Ctrl+S)", theme, EdSaveClicked, "accent")
    AddDarkButton(g, "x" (margin + 198) " y680 w90 h30", "Stäng", theme, EdCloseClicked)
    ed.Status := g.Add("Text", "x" (margin + 304) " y680 w" (winW - margin * 2 - 304) " h30 0x200 c" dim " BackgroundTrans", "")

    g.OnEvent("Close", EdOnCloseEvent)
    g.OnEvent("Escape", EdEscape)

    gEd := ed
    ed.TabIdx := tabIdx
    EdRefreshTabDdl()

    g.Show("w" winW " h" winH " " GetSavedGuiPosOpts("Editor", winW, winH))
    ApplyWindowTheme(g, theme)

    EdSwitchTab(tabIdx)
    EdUpdateStatus()
}

;--------------------------------------------------
; Hjälpfunktioner
;--------------------------------------------------
EdMsg(text, title := "Snippet-redigerare", opts := "") {
    global gEd
    return MsgBox(text, title, opts " Owner" gEd.Gui.Hwnd)
}

EdGetSelItem() {
    global gEd
    ed := gEd

    if (!IsObject(ed) || ed.TabIdx < 1 || ed.TabIdx > ed.Tabs.Length)
        return 0

    tab := ed.Tabs[ed.TabIdx]

    if (ed.SelU < 1 || ed.SelU > tab.Units.Length)
        return 0

    u := tab.Units[ed.SelU]

    if (ed.SelC = 0)
        return u

    if (u.Kind != "Group" || ed.SelC > u.Children.Length)
        return 0

    return u.Children[ed.SelC]
}

EdRowText(item, isChild) {
    t := Trim(item.Title)

    if (t = "")
        t := "(namnlös)"

    if (item.Kind = "Group")
        return "▼ " t

    return isChild ? "    " t : t
}

EdFindRow(u, c) {
    global gEd

    for i, r in gEd.Rows {
        if (r.T = gEd.TabIdx && r.U = u && r.C = c)
            return i
    }

    return 0
}

EdMarkDirty() {
    global gEd
    ed := gEd

    if !IsObject(ed)
        return

    if (ed.TabIdx >= 1 && ed.TabIdx <= ed.Tabs.Length)
        ed.Tabs[ed.TabIdx].Dirty := true

    EdUpdateStatus()
}

EdAnyDirty() {
    global gEd

    if !IsObject(gEd)
        return false

    if gEd.TabsDirty
        return true

    for _, t in gEd.Tabs {
        if t.Dirty
            return true
    }

    return false
}

EdUpdateStatus() {
    global gEd

    if !IsObject(gEd)
        return

    gEd.Status.Text := EdAnyDirty() ? "● Osparade ändringar" : "Inga osparade ändringar"
}

EdFocusTitle() {
    global gEd

    try gEd.Title.Focus()
    try DllCall("user32\SendMessageW", "ptr", gEd.Title.Hwnd, "uint", 0x00B1, "ptr", 0, "ptr", -1)
}

EdGetSel(ctrl, &s, &e) {
    buf := Buffer(8, 0)
    DllCall("user32\SendMessageW", "ptr", ctrl.Hwnd, "uint", 0x00B0, "ptr", buf.Ptr, "ptr", buf.Ptr + 4)
    s := NumGet(buf, 0, "UInt")
    e := NumGet(buf, 4, "UInt")
}

EdCleanTitle(t) {
    t := Trim(RegExReplace(SanitizeForRegex(t), "[\r\n]+", " "))
    return (t = "") ? "Namnlös" : t
}

EdReactivate() {
    global gEd

    if IsObject(gEd)
        try WinActivate("ahk_id " gEd.Gui.Hwnd)
}

;--------------------------------------------------
; Läsa / skriva snippetfiler
;--------------------------------------------------
EdParseTabFile(tab) {
    tab.Header := ""
    tab.Units := []

    text := ""

    if FileExist(tab.File) {
        try text := FileRead(tab.File, "UTF-8")
        catch
            text := ""
    }

    headerLines := []
    rawUnits := []
    cur := 0
    sub := 0

    for _, rawLine in StrSplit(text, "`n", "`r") {
        line := RTrim(rawLine, "`r`n")

        lvl := ParseMdHeading(line, &hTitle)
        if (lvl = 3) {
            if IsObject(cur) {
                sub := {Title: hTitle, Lines: []}
                cur.Subs.Push(sub)
            }
        }
        else if (lvl = 2) {
            cur := {Title: hTitle, Lines: [], Subs: []}
            sub := 0
            rawUnits.Push(cur)
        }
        else {
            if IsObject(sub)
                sub.Lines.Push(rawLine)
            else if IsObject(cur)
                cur.Lines.Push(rawLine)
            else
                headerLines.Push(rawLine)
        }
    }

    tab.Header := Trim(JoinLines(headerLines), "`r`n")

    for _, ru in rawUnits {
        if (ru.Subs.Length > 0) {
            grp := {Kind: "Group", Title: ru.Title, Children: []}

            for _, s in ru.Subs
                grp.Children.Push({Kind: "Snippet", Title: s.Title, Body: Trim(JoinLines(s.Lines), "`r`n")})

            tab.Units.Push(grp)
        } else {
            tab.Units.Push({Kind: "Snippet", Title: ru.Title, Body: Trim(JoinLines(ru.Lines), "`r`n")})
        }
    }
}

EdSerializeTab(tab) {
    out := ""

    if (tab.Header != "")
        out .= tab.Header "`n`n"

    for _, u in tab.Units {
        if (u.Kind = "Group") {
            if (u.Children.Length = 0)
                continue

            out .= "## " EdCleanTitle(u.Title) "`n"

            for _, ch in u.Children
                out .= "### " EdCleanTitle(ch.Title) "`n" Trim(ch.Body, "`r`n") "`n`n"
        } else {
            out .= "## " EdCleanTitle(u.Title) "`n" Trim(u.Body, "`r`n") "`n`n"
        }
    }

    return RTrim(out, "`n") "`n"
}

EdFindBadLine(body) {
    for _, line in StrSplit(body, "`n", "`r") {
        if (SubStr(LTrim(line, " `t"), 1, 2) = "##")
            return line
    }

    return ""
}

EdValidateTab(tab) {
    for _, u in tab.Units {
        if (u.Kind = "Group") {
            for _, ch in u.Children {
                bad := EdFindBadLine(ch.Body)
                if (bad != "")
                    return EdBadLineMessage(tab, ch, bad)
            }
        } else {
            bad := EdFindBadLine(u.Body)
            if (bad != "")
                return EdBadLineMessage(tab, u, bad)
        }
    }

    return ""
}

EdBadLineMessage(tab, item, bad) {
    return "Snippeten '" item.Title "' (flik '" tab.Title "') har en rad som börjar med ##:`n`n" bad
        . "`n`nEn sådan rad tolkas som ny rubrik i snippetfilen. Ändra raden och försök igen."
}

EdBackupFile(path) {
    global SnipDir

    if !FileExist(path)
        return

    dir := SnipDir "\backup"

    if !InStr(FileExist(dir), "D")
        DirCreate(dir)

    SplitPath(path, , , , &base)
    stamp := FormatTime(A_Now, "yyyyMMdd_HHmmss")

    try FileCopy(path, dir "\" base "_" stamp ".bak", 1)

    list := ""

    Loop Files, dir "\" base "_*.bak", "F"
        list .= A_LoopFileName "`n"

    list := Trim(list, "`n")
    if (list = "")
        return

    arr := StrSplit(Sort(list), "`n")
    excess := arr.Length - 15

    if (excess > 0) {
        Loop excess {
            try FileDelete(dir "\" arr[A_Index])
        }
    }
}

EdWriteTabFile(tab) {
    try {
        EnsureParentDir(tab.File)
        EdBackupFile(tab.File)

        text := StrReplace(EdSerializeTab(tab), "`n", "`r`n")

        f := FileOpen(tab.File, "w", "UTF-8")
        f.Write(text)
        f.Close()
        return true
    } catch as err {
        EdMsg("Kunde inte spara '" tab.File "':`n" err.Message, "Fel vid sparning", "Iconx")
        return false
    }
}

EdSaveClicked(*) {
    EdSaveAll()
}

EdSaveAll() {
    global gEd, SnipTabs, gSelectedTab, guiSnip
    ed := gEd

    if !IsObject(ed)
        return false

    ; 1. Validera
    for ti, tab in ed.Tabs {
        if (!tab.Loaded || !tab.Dirty)
            continue

        problem := EdValidateTab(tab)

        if (problem != "") {
            EdSwitchTab(ti)
            EdMsg(problem, "Kan inte spara", "Icon!")
            return false
        }
    }

    ; 2. Tomma grupper kan inte representeras i filformatet
    empties := ""

    for _, tab in ed.Tabs {
        if (!tab.Loaded || !tab.Dirty)
            continue

        for _, u in tab.Units {
            if (u.Kind = "Group" && u.Children.Length = 0)
                empties .= "`n  - " tab.Title " > " u.Title
        }
    }

    if (empties != "") {
        if (EdMsg("Tomma grupper kan inte sparas och hoppas över:" empties "`n`nSpara ändå?", "Tomma grupper", "YN Icon?") != "Yes")
            return false
    }

    ; 3. Skriv filer (med säkerhetskopia i Snippets\backup)
    for _, tab in ed.Tabs {
        if (!tab.Loaded || !tab.Dirty)
            continue

        if !EdWriteTabFile(tab)
            return false

        tab.Dirty := false
    }

    ; 4. Fliklistan
    tabsChanged := ed.TabsDirty

    if tabsChanged {
        newTabs := []

        for _, t in ed.Tabs
            newTabs.Push({Title: t.Title, File: t.File, Items: []})

        SnipTabs := newTabs
        SaveTabsConfig(SnipTabs)
        ed.TabsDirty := false
    }

    ; 5. Uppdatera huvudfönstret
    if tabsChanged {
        LoadAllSnips()

        if (gSelectedTab > SnipTabs.Length || gSelectedTab < 1)
            gSelectedTab := 1

        if IsObject(guiSnip) {
            if MainGuiVisible() {
                BuildMainGui(gSelectedTab)
                SetTimer(EdReactivate, -150)
            } else {
                DestroyMainGui()
                SetTimer(PrebuildMainGui, -200)
            }
        }
    } else {
        ReloadAllSnips()
    }

    EdUpdateStatus()
    return true
}

;--------------------------------------------------
; Stänga
;--------------------------------------------------
EdConfirmClose() {
    if !EdAnyDirty()
        return true

    res := EdMsg("Du har osparade ändringar. Spara innan du stänger?", "Snippet-redigerare", "YNC Icon?")

    if (res = "Cancel")
        return false

    if (res = "Yes")
        return EdSaveAll()

    return true
}

EdCleanup() {
    global gEd

    if !IsObject(gEd)
        return

    SaveGuiPosition(gEd.Gui, "Editor")
    UnregisterListViewHeaderTheme(gEd.Lv)
    UnregisterListViewHeaderTheme(gEd.VarLv)
}

; Stängning via X-knappen: returnera true för att avbryta stängningen
EdOnCloseEvent(*) {
    global gEd

    if !IsObject(gEd)
        return

    if !EdConfirmClose()
        return true

    EdCleanup()
    g := gEd.Gui
    gEd := 0
    try g.Destroy()
}

EdEscape(*) {
    EdCloseClicked()
}

EdCloseClicked(*) {
    global gEd

    if !IsObject(gEd)
        return

    if !EdConfirmClose()
        return

    EdCleanup()
    g := gEd.Gui
    gEd := 0
    try g.Destroy()
}

;--------------------------------------------------
; Flikar
;--------------------------------------------------
EdRefreshTabDdl() {
    global gEd
    ed := gEd

    titles := []

    for _, t in ed.Tabs
        titles.Push(t.Title)

    ed.TabDdl.Delete()
    ed.TabDdl.Add(titles)

    if (ed.TabIdx >= 1 && ed.TabIdx <= ed.Tabs.Length)
        ed.TabDdl.Choose(ed.TabIdx)
}

EdTabDdlChanged(ctrl, *) {
    global gEd

    if !IsObject(gEd)
        return

    idx := ctrl.Value

    if (idx >= 1 && idx != gEd.TabIdx)
        EdSwitchTab(idx)
}

EdSwitchTab(idx) {
    global gEd
    ed := gEd

    if (idx < 1 || idx > ed.Tabs.Length)
        return

    EdClearFilter()
    ed.TabIdx := idx
    tab := ed.Tabs[idx]

    if !tab.Loaded {
        EdParseTabFile(tab)
        tab.Loaded := true
    }

    try ed.TabDdl.Choose(idx)

    ed.SelU := 0
    ed.SelC := 0
    EdRefreshList()

    if (ed.Rows.Length > 0)
        EdSelectRow(1)
}

EdTabFileUsed(file) {
    global gEd

    for _, t in gEd.Tabs {
        if (t.File = file)
            return true
    }

    return false
}

EdNewTabClicked(*) {
    global gEd, SnipDir
    ed := gEd

    cancelled := false
    name := PromptText(ed.Gui, "Ny flik", "Namn på den nya fliken:", "", &cancelled)

    if (cancelled || name = "")
        return

    name := StrReplace(name, "|", "/")
    base := MakeSafeFileName(name)
    file := SnipDir "\" base ".txt"
    n := 2

    while (FileExist(file) || EdTabFileUsed(file)) {
        file := SnipDir "\" base "_" n ".txt"
        n += 1
    }

    ed.Tabs.Push({Title: name, File: file, Loaded: true, Dirty: true, Header: "", Units: []})
    ed.TabsDirty := true
    ed.TabIdx := ed.Tabs.Length

    EdRefreshTabDdl()
    EdSwitchTab(ed.TabIdx)
    EdUpdateStatus()
}

EdRenameTabClicked(*) {
    global gEd
    ed := gEd

    tab := ed.Tabs[ed.TabIdx]

    cancelled := false
    name := PromptText(ed.Gui, "Byt namn på flik", "Nytt namn:", tab.Title, &cancelled)

    if (cancelled || name = "")
        return

    name := StrReplace(name, "|", "/")

    if (name == tab.Title)
        return

    tab.Title := name
    ed.TabsDirty := true

    EdRefreshTabDdl()
    EdUpdateStatus()
}

EdDeleteTabClicked(*) {
    global gEd
    ed := gEd

    if (ed.Tabs.Length <= 1) {
        EdMsg("Det måste finnas minst en flik.", "Ta bort flik", "Icon!")
        return
    }

    tab := ed.Tabs[ed.TabIdx]

    msg := "Ta bort fliken '" tab.Title "' från verktyget?`n`nSnippetfilen " tab.File " raderas inte från disk."

    if (EdMsg(msg, "Ta bort flik", "YN Icon?") != "Yes")
        return

    ed.Tabs.RemoveAt(ed.TabIdx)
    ed.TabsDirty := true

    if (ed.TabIdx > ed.Tabs.Length)
        ed.TabIdx := ed.Tabs.Length

    EdRefreshTabDdl()
    EdSwitchTab(ed.TabIdx)
    EdUpdateStatus()
}

EdMoveTabClicked(dir, *) {
    global gEd
    ed := gEd

    i := ed.TabIdx
    j := i + dir

    if (j < 1 || j > ed.Tabs.Length)
        return

    tmp := ed.Tabs[i]
    ed.Tabs[i] := ed.Tabs[j]
    ed.Tabs[j] := tmp

    ed.TabIdx := j
    ed.TabsDirty := true

    EdRefreshTabDdl()
    EdUpdateStatus()
}

EdGlobalsClicked(*) {
    global gEd

    ShowGlobalVarsDialog(gEd.Gui)

    if IsObject(gEd)
        EdUpdateSummary()
}

;--------------------------------------------------
; Listan
;--------------------------------------------------
EdRefreshList(selU := 0, selC := 0) {
    global gEd
    ed := gEd

    tab := ed.Tabs[ed.TabIdx]
    lv := ed.Lv

    ed.Busy := true
    ed.Rows := []

    lv.Opt("-Redraw")
    lv.Delete()

    q := ed.HasOwnProp("Filter") ? Trim(ed.Filter) : ""

    if (q != "") {
        ; Sökning: träffar från ALLA flikar, visas som "Flik › Grupp › Titel"
        for ti, t in ed.Tabs {
            if !t.Loaded {
                EdParseTabFile(t)
                t.Loaded := true
            }

            for ui, u in t.Units {
                if (u.Kind = "Group") {
                    grpHit := QueryMatches(q, u.Title)

                    for ci, ch in u.Children {
                        if (grpHit || QueryMatches(q, ch.Title "`n" ch.Body)) {
                            ed.Rows.Push({T: ti, U: ui, C: ci})
                            lv.Add("", EdSearchLabel(t, u, ch))
                        }
                    }
                } else if QueryMatches(q, u.Title "`n" u.Body) {
                    ed.Rows.Push({T: ti, U: ui, C: 0})
                    lv.Add("", EdSearchLabel(t, 0, u))
                }
            }
        }
    } else {
        for ui, u in tab.Units {
            ed.Rows.Push({T: ed.TabIdx, U: ui, C: 0})
            lv.Add("", EdRowText(u, false))

            if (u.Kind = "Group") {
                for ci, ch in u.Children {
                    ed.Rows.Push({T: ed.TabIdx, U: ui, C: ci})
                    lv.Add("", EdRowText(ch, true))
                }
            }
        }
    }

    lvW := 0
    lv.GetPos(, , &lvW)
    lv.ModifyCol(1, Max(lvW - 25, 120))
    lv.Opt("+Redraw")

    ed.Busy := false

    target := EdFindRow(selU, selC)

    if (selU > 0 && target > 0) {
        EdSelectRow(target)
    } else {
        ed.SelU := 0
        ed.SelC := 0
        EdLoadSelection()
    }
}

EdSelectRow(row) {
    global gEd
    ed := gEd

    if (row < 1 || row > ed.Rows.Length)
        return

    ed.Busy := true
    try ed.Lv.Modify(row, "Select Focus Vis")
    ed.Busy := false

    r := ed.Rows[row]
    EdSetTabQuiet(r.T)
    ed.SelU := r.U
    ed.SelC := r.C
    EdLoadSelection()
}

EdListSelect(ctrl, item, selected) {
    global gEd
    ed := gEd

    if (!IsObject(ed) || ed.Busy)
        return

    row := ed.Lv.GetNext(0)

    if (row >= 1 && row <= ed.Rows.Length) {
        r := ed.Rows[row]

        if (r.T = ed.TabIdx && r.U = ed.SelU && r.C = ed.SelC)
            return

        EdSetTabQuiet(r.T)
        ed.SelU := r.U
        ed.SelC := r.C
    } else {
        if (ed.SelU = 0 && ed.SelC = 0)
            return

        ed.SelU := 0
        ed.SelC := 0
    }

    EdLoadSelection()
}

EdFillGroupDdl() {
    global gEd
    ed := gEd

    tab := ed.Tabs[ed.TabIdx]
    items := ["(Ingen grupp)"]
    ed.GroupMap := [0]
    cur := 1

    for ui, u in tab.Units {
        if (u.Kind != "Group")
            continue

        t := Trim(u.Title)
        items.Push((t = "") ? "(namnlös)" : t)
        ed.GroupMap.Push(ui)

        if (ui = ed.SelU && ed.SelC > 0)
            cur := ed.GroupMap.Length
    }

    ed.GroupDdl.Delete()
    ed.GroupDdl.Add(items)
    ed.GroupDdl.Choose(cur)
}

EdLoadSelection() {
    global gEd
    ed := gEd

    item := EdGetSelItem()
    ed.Loading := true

    if !IsObject(item) {
        ed.Title.Value := ""
        ed.Title.Enabled := false
        ed.GroupDdl.Delete()
        ed.GroupDdl.Enabled := false
        ed.Body.Value := ""
        ed.Body.Enabled := false
        EdFillVarList("", "Välj en snippet eller grupp i listan, eller skapa en ny.")
    }
    else if (item.Kind = "Group") {
        ed.Title.Enabled := true
        ed.Title.Value := item.Title
        ed.GroupDdl.Delete()
        ed.GroupDdl.Enabled := false
        ed.Body.Value := ""
        ed.Body.Enabled := false
        EdFillVarList("", "Grupprubrik med " item.Children.Length " snippets - byt namn i fältet Titel.")
    }
    else {
        ed.Title.Enabled := true
        ed.Title.Value := item.Title
        EdFillGroupDdl()
        ed.GroupDdl.Enabled := true
        ed.Body.Enabled := true
        ed.Body.Value := StrReplace(item.Body, "`n", "`r`n")
        EdFillVarList(item.Body)
    }

    ed.Loading := false
    EdUpdateButtons()
}

EdUpdateSummary() {
    global gEd

    item := EdGetSelItem()

    if (!IsObject(item) || item.Kind = "Group")
        return

    EdFillVarList(item.Body)
}

EdUpdateButtons() {
    global gEd
    ed := gEd

    item := EdGetSelItem()
    hasSel := IsObject(item)
    isSnippet := (hasSel && item.Kind != "Group")

    SetControlEnabled(ed.BtnDup, hasSel)
    SetControlEnabled(ed.BtnDel, hasSel)
    SetControlEnabled(ed.BtnUp, hasSel)
    SetControlEnabled(ed.BtnDown, hasSel)
    SetControlEnabled(ed.BtnTest, isSnippet)
    SetControlEnabled(ed.BtnEditVar, isSnippet)

    for _, b in ed.InsBtns
        SetControlEnabled(b, isSnippet)
}

; Beskriver variablerna i en snippet i klartext (visas under textfältet)
DescribeSnippetVariables(body) {
    body := SanitizeForRegex(body)
    lines := []

    for _, spec in CollectSnippetVariableSpecs(body) {
        line := "• " PrettyVarName(spec.Name) " - "

        switch spec.Kind {
            case "dropdown":
                line .= "rullista (" WizardJoinOptions(spec.Options) ")"
            case "radio":
                line .= "radioknappar (" WizardJoinOptions(spec.Options) ")"
            default:
                line .= "textfält"
        }

        if (spec.Default != "")
            line .= ", standard: " spec.Default

        lines.Push(line)
    }

    for _, grp in GetSnippetChoiceGroups(body)
        lines.Push("• Kryssrutor - " WizardJoinOptions(grp.Options))

    openCount := 0
    closeCount := 0
    StrReplace(body, "[[REPEAT]]", "", , &openCount)
    StrReplace(body, "[[/REPEAT]]", "", , &closeCount)

    if (openCount > 0 || closeCount > 0) {
        if (openCount != closeCount)
            lines.Push("⚠ [[REPEAT]] och [[/REPEAT]] måste finnas lika många gånger.")
        else if (openCount > 1)
            lines.Push("⚠ Bara det första upprepa-blocket används (" openCount " finns).")
        else
            lines.Push("• Upprepa-block")
    }

    pos := 1
    seenG := Map()

    while pos2 := RegExMatch(body, "\{\{@([^{}|:]+)(?::([^{}|]*))?\}\}", &m, pos) {
        gn := Trim(m[1])

        if !seenG.Has(gn) {
            seenG[gn] := true

            if IsKnownGlobalName(gn)
                lines.Push("• Global: @" gn)
            else
                lines.Push("⚠ Okänd global variabel @" gn " (skapa den under Globala variabler)")
        }

        pos := pos2 + StrLen(m[0])
    }

    if (EdFindBadLine(body) != "")
        lines.Push("⚠ En rad börjar med ## - det tolkas som rubrik och måste ändras innan du kan spara.")

    if (lines.Length = 0)
        return "Inga variabler - texten skickas precis som den står."

    out := ""

    for i, l in lines
        out .= (i = 1 ? "" : "`r`n") l

    return out
}

;--------------------------------------------------
; Live-ändringar av titel / text / grupp
;--------------------------------------------------
EdTitleChanged(ctrl, *) {
    global gEd
    ed := gEd

    if (!IsObject(ed) || ed.Loading)
        return

    item := EdGetSelItem()
    if !IsObject(item)
        return

    v := ctrl.Value
    if (v == item.Title)
        return

    item.Title := v

    row := EdFindRow(ed.SelU, ed.SelC)

    if (row > 0) {
        ed.Busy := true
        try ed.Lv.Modify(row, "", EdCurrentRowLabel(item))
        ed.Busy := false
    }

    EdMarkDirty()
}

EdBodyChanged(ctrl, *) {
    global gEd
    ed := gEd

    if (!IsObject(ed) || ed.Loading)
        return

    item := EdGetSelItem()
    if (!IsObject(item) || item.Kind = "Group")
        return

    v := StrReplace(StrReplace(ctrl.Value, "`r`n", "`n"), "`r", "`n")
    ; Sanera har: inklistrad text kan innehalla ogiltiga tecken som PCRE
    ; vagrar ata (se SanitizeForRegex). Da sparas aven filen ren.
    v := SanitizeForRegex(v)
    if (v == item.Body)
        return

    item.Body := v
    EdFillVarList(v)
    EdMarkDirty()
}

EdGroupChanged(ctrl, *) {
    global gEd
    ed := gEd

    if (!IsObject(ed) || ed.Loading)
        return

    item := EdGetSelItem()
    if (!IsObject(item) || item.Kind = "Group")
        return

    idx := ctrl.Value
    if (idx < 1 || idx > ed.GroupMap.Length)
        return

    targetU := ed.GroupMap[idx]
    currentU := (ed.SelC > 0) ? ed.SelU : 0

    if (targetU = currentU)
        return

    tab := ed.Tabs[ed.TabIdx]
    srcU := ed.SelU
    srcC := ed.SelC

    if (srcC > 0) {
        tab.Units[srcU].Children.RemoveAt(srcC)
    } else {
        tab.Units.RemoveAt(srcU)

        if (targetU > srcU)
            targetU -= 1
    }

    if (targetU = 0) {
        insertPos := (srcC > 0) ? srcU + 1 : tab.Units.Length + 1
        tab.Units.InsertAt(insertPos, item)
        newU := insertPos
        newC := 0
    } else {
        tab.Units[targetU].Children.Push(item)
        newU := targetU
        newC := tab.Units[targetU].Children.Length
    }

    EdMarkDirty()
    EdRefreshList(newU, newC)
}

;--------------------------------------------------
; Lägga till / duplicera / ta bort / flytta / sortera
;--------------------------------------------------
EdAddSnippetClicked(*) {
    global gEd
    ed := gEd
    EdClearFilter()

    tab := ed.Tabs[ed.TabIdx]
    newItem := {Kind: "Snippet", Title: "Ny snippet", Body: ""}

    if (ed.SelU > 0 && ed.SelU <= tab.Units.Length) {
        u := tab.Units[ed.SelU]

        if (u.Kind = "Group") {
            pos := (ed.SelC > 0) ? ed.SelC + 1 : u.Children.Length + 1
            u.Children.InsertAt(pos, newItem)
            newU := ed.SelU
            newC := pos
        } else {
            tab.Units.InsertAt(ed.SelU + 1, newItem)
            newU := ed.SelU + 1
            newC := 0
        }
    } else {
        tab.Units.Push(newItem)
        newU := tab.Units.Length
        newC := 0
    }

    EdMarkDirty()
    EdRefreshList(newU, newC)
    EdFocusTitle()
}

EdAddGroupClicked(*) {
    global gEd
    ed := gEd
    EdClearFilter()

    tab := ed.Tabs[ed.TabIdx]
    grp := {Kind: "Group", Title: "Ny grupp", Children: [{Kind: "Snippet", Title: "Ny snippet", Body: ""}]}

    pos := (ed.SelU > 0) ? ed.SelU + 1 : tab.Units.Length + 1
    tab.Units.InsertAt(pos, grp)

    EdMarkDirty()
    EdRefreshList(pos, 0)
    EdFocusTitle()
}

EdCloneItem(item) {
    if (item.Kind = "Group") {
        copy := {Kind: "Group", Title: item.Title " (kopia)", Children: []}

        for _, ch in item.Children
            copy.Children.Push({Kind: "Snippet", Title: ch.Title, Body: ch.Body})

        return copy
    }

    return {Kind: "Snippet", Title: item.Title " (kopia)", Body: item.Body}
}

EdDuplicateClicked(*) {
    global gEd
    ed := gEd
    EdClearFilter()

    item := EdGetSelItem()
    if !IsObject(item)
        return

    tab := ed.Tabs[ed.TabIdx]
    copy := EdCloneItem(item)

    if (ed.SelC > 0) {
        tab.Units[ed.SelU].Children.InsertAt(ed.SelC + 1, copy)
        newU := ed.SelU
        newC := ed.SelC + 1
    } else {
        tab.Units.InsertAt(ed.SelU + 1, copy)
        newU := ed.SelU + 1
        newC := 0
    }

    EdMarkDirty()
    EdRefreshList(newU, newC)
}

EdDeleteClicked(*) {
    global gEd
    ed := gEd

    item := EdGetSelItem()
    if !IsObject(item)
        return

    tab := ed.Tabs[ed.TabIdx]
    title := Trim(item.Title)

    if (item.Kind = "Group")
        msg := "Ta bort gruppen '" title "' och alla " item.Children.Length " snippets i den?"
    else
        msg := "Ta bort snippeten '" title "'?"

    if (EdMsg(msg, "Ta bort", "YN Icon?") != "Yes")
        return

    srcU := ed.SelU
    srcC := ed.SelC

    if (srcC > 0) {
        children := tab.Units[srcU].Children
        children.RemoveAt(srcC)

        if (children.Length > 0) {
            newU := srcU
            newC := Min(srcC, children.Length)
        } else {
            newU := srcU
            newC := 0
        }
    } else {
        tab.Units.RemoveAt(srcU)
        newU := Min(srcU, tab.Units.Length)
        newC := 0
    }

    EdMarkDirty()
    EdRefreshList(newU, newC)
}

EdMoveClicked(dir, *) {
    global gEd
    ed := gEd

    item := EdGetSelItem()
    if !IsObject(item)
        return

    tab := ed.Tabs[ed.TabIdx]

    if (ed.SelC > 0) {
        list := tab.Units[ed.SelU].Children
        i := ed.SelC
    } else {
        list := tab.Units
        i := ed.SelU
    }

    j := i + dir

    if (j < 1 || j > list.Length)
        return

    tmp := list[i]
    list[i] := list[j]
    list[j] := tmp

    EdMarkDirty()

    if (ed.SelC > 0)
        EdRefreshList(ed.SelU, j)
    else
        EdRefreshList(j, 0)
}

SortItemsByTitle(list) {
    n := list.Length

    Loop n - 1 {
        i := A_Index + 1
        cur := list[i]
        j := i - 1

        while (j >= 1 && StrCompare(list[j].Title, cur.Title, "Locale") > 0) {
            list[j + 1] := list[j]
            j -= 1
        }

        list[j + 1] := cur
    }
}

EdSortClicked(*) {
    global gEd
    ed := gEd

    tab := ed.Tabs[ed.TabIdx]

    if (ed.SelC > 0) {
        list := tab.Units[ed.SelU].Children
        what := "snippets i gruppen '" Trim(tab.Units[ed.SelU].Title) "'"
    } else {
        list := tab.Units
        what := "alla grupper och snippets på översta nivån i fliken '" tab.Title "'"
    }

    if (list.Length < 2)
        return

    if (EdMsg("Sortera " what " i bokstavsordning A-Ö?", "Sortera", "YN Icon?") != "Yes")
        return

    SortItemsByTitle(list)

    EdMarkDirty()
    EdRefreshList()
}

;--------------------------------------------------
; Variabler och test
;--------------------------------------------------
; kind: 1-4 och 6 öppnar variabeldialogen, 5 lägger ett upprepa-block runt markeringen,
; "{Tab}" / "{Enter}" infogar en tangent direkt
EdInsertVariableClicked(kind, *) {
    global gEd
    ed := gEd

    item := EdGetSelItem()
    if (!IsObject(item) || item.Kind = "Group")
        return

    EdGetSel(ed.Body, &s, &e)

    ; EM_GETSEL räknar radbrytningar som två tecken (CRLF). .Value ger bara LF, så
    ; positionen hamnade fel för allt efter första raden - använd råtexten (.Text).
    v := StrReplace(ed.Body.Text, "`r`n", "`n")
    v := StrReplace(v, "`n", "`r`n")
    selText := StrReplace(SubStr(v, s + 1, e - s), "`r`n", "`n")

    if (kind = "{Tab}" || kind = "{Enter}") {
        ins := kind
    } else {
        ins := ShowVariableWizard(ed.Gui, kind, selText)

        if !IsObject(gEd)
            return

        if (ins = "") {
            try ed.Body.Focus()
            return
        }
    }

    ins := StrReplace(ins, "`n", "`r`n")
    newV := SubStr(v, 1, s) . ins . SubStr(v, e + 1)

    ed.Body.Value := newV

    caret := s + StrLen(ins)
    DllCall("user32\SendMessageW", "ptr", ed.Body.Hwnd, "uint", 0x00B1, "ptr", caret, "ptr", caret)
    DllCall("user32\SendMessageW", "ptr", ed.Body.Hwnd, "uint", 0x00B7, "ptr", 0, "ptr", 0)

    try ed.Body.Focus()
    EdBodyChanged(ed.Body)
}

EdTestClicked(*) {
    global gEd, gSuppressVarMemory
    ed := gEd

    item := EdGetSelItem()
    if (!IsObject(item) || item.Kind = "Group")
        return

    cancelled := false
    result := ""

    ed.Gui.Opt("+Disabled")
    gSuppressVarMemory := true

    try {
        result := FillSnippetVariables(item.Body, &cancelled, "Testa snippet")
    } finally {
        gSuppressVarMemory := false

        if IsObject(gEd)
            gEd.Gui.Opt("-Disabled")
    }

    if (!IsObject(gEd) || cancelled)
        return

    try WinActivate("ahk_id " ed.Gui.Hwnd)

    shown := result
    if (StrLen(shown) > 2500)
        shown := SubStr(shown, 1, 2500) "`n[...]"

    EdMsg(shown, "Resultat (så här skickas texten)", "Iconi")
}


;==================================================
; Ny design: typsnitt, GDI+, växlar, hover och tangentbordsnavigering
;==================================================
FontExists(name) {
    found := false

    try {
        hdc := DllCall("user32\GetDC", "ptr", 0, "ptr")
        hf := DllCall("gdi32\CreateFontW", "int", -12, "int", 0, "int", 0, "int", 0, "int", 400
            , "uint", 0, "uint", 0, "uint", 0, "uint", 1, "uint", 0, "uint", 0, "uint", 0, "uint", 0
            , "wstr", name, "ptr")

        if hf {
            old := DllCall("gdi32\SelectObject", "ptr", hdc, "ptr", hf, "ptr")
            buf := Buffer(256, 0)
            DllCall("gdi32\GetTextFaceW", "ptr", hdc, "int", 100, "ptr", buf)
            found := (StrGet(buf, "UTF-16") = name)
            DllCall("gdi32\SelectObject", "ptr", hdc, "ptr", old, "ptr")
            DllCall("gdi32\DeleteObject", "ptr", hf)
        }

        DllCall("user32\ReleaseDC", "ptr", 0, "ptr", hdc)
    }

    return found
}

; Ikonfonten som används inuti egenritade knappar
GetIconFontHandle() {
    global IconFont
    static hf := 0

    if !hf {
        hf := DllCall("gdi32\CreateFontW", "int", -Round(11 * A_ScreenDPI / 72), "int", 0, "int", 0, "int", 0, "int", 400
            , "uint", 0, "uint", 0, "uint", 0, "uint", 1, "uint", 0, "uint", 0, "uint", 5, "uint", 0
            , "wstr", IconFont, "ptr")
    }

    return hf
}

InitGdip() {
    static token := 0

    if token
        return

    DllCall("kernel32\LoadLibraryW", "wstr", "gdiplus", "ptr")
    si := Buffer(A_PtrSize = 8 ? 24 : 16, 0)
    NumPut("UInt", 1, si, 0)
    DllCall("gdiplus\GdiplusStartup", "ptr*", &token, "ptr", si, "ptr", 0)
}

GpFillRound(g, x, y, w, h, r, hex) {
    if (w <= 0 || h <= 0 || hex = "")
        return

    brush := 0
    DllCall("gdiplus\GdipCreateSolidFill", "uint", 0xFF000000 | Integer("0x" hex), "ptr*", &brush)
    if !brush
        return

    d := Min(r * 2, w, h)

    if (d < 2) {
        DllCall("gdiplus\GdipFillRectangle", "ptr", g, "ptr", brush, "float", x, "float", y, "float", w, "float", h)
    } else {
        path := 0
        DllCall("gdiplus\GdipCreatePath", "int", 0, "ptr*", &path)

        if path {
            DllCall("gdiplus\GdipAddPathArc", "ptr", path, "float", x,         "float", y,         "float", d, "float", d, "float", 180, "float", 90)
            DllCall("gdiplus\GdipAddPathArc", "ptr", path, "float", x + w - d, "float", y,         "float", d, "float", d, "float", 270, "float", 90)
            DllCall("gdiplus\GdipAddPathArc", "ptr", path, "float", x + w - d, "float", y + h - d, "float", d, "float", d, "float", 0,   "float", 90)
            DllCall("gdiplus\GdipAddPathArc", "ptr", path, "float", x,         "float", y + h - d, "float", d, "float", d, "float", 90,  "float", 90)
            DllCall("gdiplus\GdipClosePathFigure", "ptr", path)
            DllCall("gdiplus\GdipFillPath", "ptr", g, "ptr", brush, "ptr", path)
            DllCall("gdiplus\GdipDeletePath", "ptr", path)
        }
    }

    DllCall("gdiplus\GdipDeleteBrush", "ptr", brush)
}

GpFillEllipse(g, x, y, w, h, hex) {
    brush := 0
    DllCall("gdiplus\GdipCreateSolidFill", "uint", 0xFF000000 | Integer("0x" hex), "ptr*", &brush)
    if !brush
        return

    DllCall("gdiplus\GdipFillEllipse", "ptr", g, "ptr", brush, "float", x, "float", y, "float", w, "float", h)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", brush)
}

;--------------------------------------------------
; Hover på egna knappar
;--------------------------------------------------
WM_MOUSEMOVE_BTN(wParam, lParam, msg, hwnd) {
    global gBtnMeta, gHotBtn

    if (!IsSet(gBtnMeta) || !gBtnMeta.Has(hwnd) || gHotBtn = hwnd)
        return

    old := gHotBtn
    gHotBtn := hwnd

    if old
        DllCall("InvalidateRect", "ptr", old, "ptr", 0, "int", false)

    tme := Buffer(8 + A_PtrSize * 2, 0)
    NumPut("UInt", tme.Size, tme, 0)
    NumPut("UInt", 0x2, tme, 4)
    NumPut("Ptr", hwnd, tme, 8)
    DllCall("user32\TrackMouseEvent", "ptr", tme)

    DllCall("InvalidateRect", "ptr", hwnd, "ptr", 0, "int", false)
}

WM_MOUSELEAVE_BTN(wParam, lParam, msg, hwnd) {
    global gHotBtn

    if (!IsSet(gHotBtn) || gHotBtn != hwnd)
        return

    gHotBtn := 0
    DllCall("InvalidateRect", "ptr", hwnd, "ptr", 0, "int", false)
}

;--------------------------------------------------
; Växel (ersätter kryssrutor). callback(state) anropas med true/false.
;--------------------------------------------------
AddToggle(guiObj, opts, label, theme, checked, callback, back := "") {
    global gBtnMeta

    btn := AddDarkButton(guiObj, opts, label, theme, ToggleClicked.Bind(callback), "toggle", "", back)
    gBtnMeta[btn.Hwnd].Checked := checked ? true : false
    return btn
}

ToggleClicked(callback, btn, info := "") {
    global gBtnMeta

    if !gBtnMeta.Has(btn.Hwnd)
        return

    m := gBtnMeta[btn.Hwnd]
    m.Checked := !m.Checked
    DllCall("InvalidateRect", "ptr", btn.Hwnd, "ptr", 0, "int", false)
    callback(m.Checked)
}

SetToggle(btn, state) {
    global gBtnMeta

    if (!IsObject(btn) || !gBtnMeta.Has(btn.Hwnd))
        return

    gBtnMeta[btn.Hwnd].Checked := state ? true : false
    DllCall("InvalidateRect", "ptr", btn.Hwnd, "ptr", 0, "int", false)
}

; Mörkt tema på vanliga kryssrutor/radioknappar (variabeldialogerna)
ApplyCheckTheme(ctrl, theme) {
    if (theme.Mode != "dark")
        return

    try {
        AllowDarkForHwnd(ctrl.Hwnd, true)
        DllCall("uxtheme\SetWindowTheme", "ptr", ctrl.Hwnd, "wstr", "DarkMode_Explorer", "ptr", 0)
    }
}

;--------------------------------------------------
; Tangentbord i huvudfönstret
;   ↑/↓ i sökrutan flyttar markeringen, Enter kör primär åtgärd,
;   Ctrl+Enter skriver, Shift+Enter lägger i/tar ur kö, Ctrl+Tab byter flik
;--------------------------------------------------
MainFocusHwnd() {
    global guiSnip

    if !IsObject(guiSnip)
        return 0

    try {
        if !WinActive("ahk_id " guiSnip.Hwnd)
            return 0
    } catch {
        return 0
    }

    return DllCall("user32\GetFocus", "ptr")
}

MainSearchFocused() {
    global gSearchEdit

    h := MainFocusHwnd()
    return (h && IsObject(gSearchEdit) && h = gSearchEdit.Hwnd) ? true : false
}

MainListOrSearchFocused() {
    global gSearchEdit, gSnipLv, gHistoryLv, gQueueLv

    h := MainFocusHwnd()
    if !h
        return false

    for _, c in [gSearchEdit, gSnipLv, gHistoryLv, gQueueLv] {
        if (IsObject(c) && c.Hwnd = h)
            return true
    }

    return false
}

MainGuiIsActive() {
    return MainFocusHwnd() ? true : false
}

MainNavMove(dir) {
    global gActiveSource, gSnipLv, gHistoryLv, gQueueLv
    global gVisibleSnippets, gVisibleHistory, gSendQueue
    global gSelectedSnippetRow, gSelectedHistoryRow, gSelectedQueueRow

    switch gActiveSource {
        case "history":
            count := gVisibleHistory.Length
            if (count = 0 || !IsObject(gHistoryLv))
                return

            row := Max(1, Min(count, gSelectedHistoryRow + dir))
            gHistoryLv.Modify(row, "Select Focus Vis")
            gSelectedHistoryRow := row
            SetActiveSource("history", false)
            UpdateHistoryPinButton()
            UpdateHistoryPreview()

        case "queue":
            count := gSendQueue.Length
            if (count = 0 || !IsObject(gQueueLv))
                return

            row := Max(1, Min(count, gSelectedQueueRow + dir))
            gQueueLv.Modify(row, "Select Focus Vis")
            gSelectedQueueRow := row
            SetActiveSource("queue", false)
            UpdateQueuePreview()
            UpdateCommonActionButtons()

        default:
            count := gVisibleSnippets.Length
            if (count = 0 || !IsObject(gSnipLv))
                return

            row := gSelectedSnippetRow + dir

            ; hoppa över grupprubriker
            while (row >= 1 && row <= count && gVisibleSnippets[row].RowType != "Snippet")
                row += dir

            if (row < 1 || row > count)
                return

            gSnipLv.Modify(row, "Select Focus Vis")
            gSelectedSnippetRow := row
            SetActiveSource("snippet", false)
            UpdateSnippetPreview()
            UpdateCommonActionButtons()
    }
}

MainCycleTab(dir) {
    global SnipTabs, gSelectedTab

    n := SnipTabs.Length
    if (n < 2)
        return

    idx := gSelectedTab + dir
    if (idx < 1)
        idx := n
    else if (idx > n)
        idx := 1

    SwitchTab(idx)
}

#HotIf MainSearchFocused()
Up::MainNavMove(-1)
Down::MainNavMove(1)
#HotIf

#HotIf MainListOrSearchFocused()
Enter::CommonRunButtonClicked("normal")
NumpadEnter::CommonRunButtonClicked("normal")
^Enter::CommonRunButtonClicked("autotype")
+Enter::CommonQueueToggleClicked()
#HotIf

#HotIf MainGuiIsActive()
^Tab::MainCycleTab(1)
^+Tab::MainCycleTab(-1)
^l::RunLogin("raw")
#HotIf

;--------------------------------------------------
; Login: användarnamn, Tab, lösenord, Enter - utan att slå på något läge först
;--------------------------------------------------
LoginMenuNoop(*) {
}

LoginButtonClicked(btn := "", info := "") {
    global gSendQueue, gLoginMenu

    m := Menu()
    src := (gSendQueue.Length > 0) ? "Från kön (" gSendQueue.Length " poster)" : "Från de 2 senaste urklippen"

    m.Add(src, LoginMenuNoop)
    m.Disable(src)
    m.Add()
    m.Add("Råtext`tCtrl+L", RunLogin.Bind("raw"))
    m.Add("Skriv", RunLogin.Bind("autotype"))
    m.Add("ASCII", RunLogin.Bind("ascii"))
    m.Add("Klistra in", RunLogin.Bind("normal"))
    m.Default := "Råtext`tCtrl+L"

    gLoginMenu := m
    m.Show()
}

RunLogin(mode, *) {
    global gSendQueue, gLoginMode

    if (gSendQueue.Length > 0) {
        gLoginMode := true
        try RunQueue(mode)
        finally gLoginMode := false

        UpdateActiveSourceUi()
        return
    }

    items := GetLatestTwoUnpinnedClipboardItems()

    if (!IsObject(items) || items.Length < 2) {
        ShowMsg "Lägg användarnamn och lösenord i kön, eller kopiera dem efter varandra (användarnamn först)."
        return
    }

    if (items[1].Type != "text" || items[2].Type != "text" || items[1].Text = "" || items[2].Text = "") {
        ShowMsg "Login kräver två textposter (användarnamn och lösenord)."
        return
    }

    keepOpen := PrepareMainGuiForSend()
    try SendLoginSequence([items[1].Text, items[2].Text], mode, true)
    finally FinishGuiAfterSend(keepOpen)
}

;--------------------------------------------------
; Sök: markera första träffen så att Enter kör den direkt
;--------------------------------------------------
SelectFirstSearchHit() {
    global gSearchText, gSnipLv, gHistoryLv, gVisibleSnippets, gVisibleHistory
    global gSelectedSnippetRow, gSelectedHistoryRow

    if (Trim(gSearchText) = "")
        return

    if (gVisibleSnippets.Length > 0 && IsObject(gSnipLv)) {
        gSnipLv.Modify(1, "Select Vis")
        gSelectedSnippetRow := 1
        SetActiveSource("snippet", false)
        UpdateSnippetPreview()
        UpdateCommonActionButtons()
    } else if (gVisibleHistory.Length > 0 && IsObject(gHistoryLv)) {
        gHistoryLv.Modify(1, "Select Vis")
        gSelectedHistoryRow := 1
        SetActiveSource("history", false)
        UpdateHistoryPinButton()
        UpdateHistoryPreview()
    }
}

;--------------------------------------------------
; Inställningar som överlever omstart (Snippets\window.ini, [Settings])
;--------------------------------------------------
; (inställningarna står i blocket AUTO-SETTINGS högst upp i scriptet)
LoadSettings() {
    return
}

SaveSettings() {
    global gKeepGuiOpen, gNormalDelayClick, gNormalDelayClickMs, AutotypeCharDelay
    global gQueueClearAfterRun, gSelectedTab

    body := "AutotypeCharDelay := " NormalizeAutotypeDelay(AutotypeCharDelay, 40) "`n"
        . "gKeepGuiOpen := " (gKeepGuiOpen ? "true" : "false") "`n"
        . "gNormalDelayClick := " (gNormalDelayClick ? "true" : "false") "`n"
        . "gNormalDelayClickMs := " NormalizeDelayClickMs(gNormalDelayClickMs, 300) "`n"
        . "gQueueClearAfterRun := " (gQueueClearAfterRun ? "true" : "false") "`n"
        . "gSelectedTab := " Max(1, gSelectedTab + 0)

    UpdateScriptBlock("SETTINGS", body)
}

;==================================================
; Tangenter i snippets: {Tab} och {Enter}
;==================================================
KeyTokensToChars(text) {
    text := SanitizeForRegex(text)
    text := RegExReplace(text, "i)\{Tab\}", "`t")
    return RegExReplace(text, "i)\{Enter\}", "`n")
}

; Klistrar in texten bit för bit och trycker Tab/Enter där {Tab}/{Enter} står
PasteTextWithKeys(text) {
    global abortScript, gNormalDelayClick

    text := SanitizeForRegex(text)
    savedClick := gNormalDelayClick
    pos := 1

    try {
        while p := RegExMatch(text, "i)\{(Tab|Enter)\}", &m, pos) {
            piece := SubStr(text, pos, p - pos)

            if (piece != "") {
                PasteText(piece)
                gNormalDelayClick := false     ; klicka bara före första biten
            }

            if abortScript
                return

            WaitForModifiersReleased()
            EnsureTargetWindowActive()
            Sleep 60
            SendEvent((StrLower(m[1]) = "tab") ? "{Tab}" : "{Enter}")
            Sleep 120

            pos := p + StrLen(m[0])
        }

        rest := SubStr(text, pos)
        if (rest != "")
            PasteText(rest)
    } finally {
        gNormalDelayClick := savedClick
    }
}

;==================================================
; Scriptet sparar inställningar i sig självt (blocket AUTO-SETTINGS högst upp); flikarna ligger i Snippets\tabs.txt
;==================================================
; Byter ut raderna mellan start- och slutmarkören för blocket. Returnerar true om
; blocket finns och innehållet nu stämmer (skriver bara när något faktiskt ändrats).
UpdateScriptBlock(name, body) {
    global SnipDir

    if A_IsCompiled
        return false

    startTag := ";>>> AUTO-" name
    endTag := ";<<< AUTO-" name

    try {
        text := FileRead(A_ScriptFullPath, "UTF-8")

        p1 := InStr(text, "`n" startTag)
        if !p1
            return false

        lineEnd := InStr(text, "`n", , p1 + 1)
        if !lineEnd
            return false

        p2 := InStr(text, "`n" endTag, , lineEnd)
        if (!p2 || p2 <= lineEnd)
            return false

        crlf := InStr(text, "`r`n") ? true : false
        newBody := StrReplace(body, "`r", "")
        if crlf
            newBody := StrReplace(newBody, "`n", "`r`n") "`r"

        oldBody := SubStr(text, lineEnd + 1, p2 - lineEnd - 1)
        if (oldBody == newBody)
            return true

        ; en säkerhetskopia av scriptet per dag
        try {
            dir := SnipDir "\backup"
            if !InStr(FileExist(dir), "D")
                DirCreate(dir)

            bak := dir "\script_" FormatTime(A_Now, "yyyyMMdd") ".ahk"
            if !FileExist(bak)
                FileCopy(A_ScriptFullPath, bak)
        }

        newText := SubStr(text, 1, lineEnd) . newBody . SubStr(text, p2)

        f := FileOpen(A_ScriptFullPath, "w", "UTF-8")
        f.Write(newText)
        f.Close()
        return true
    } catch {
        return false
    }
}

;==================================================
; Redigeraren: variablerna i snippeten som en lista som går att ändra
;==================================================
WizardKind(st) {
    return IsObject(st.KindDdl) ? (st.KindDdl.Value + 1) : st.KindNum
}

EdJoin(arr, sep := ", ") {
    out := ""
    for i, v in arr
        out .= (i = 1 ? "" : sep) v
    return out
}

; Hittar allt "speciellt" i snippettexten. Edit = går att ändra via dialogen.
EdCollectVarItems(body) {
    body := SanitizeForRegex(body)
    items := []

    for _, spec in CollectSnippetVariableSpecs(body) {
        switch spec.Kind {
            case "dropdown":
                kind := 2
                typeText := "Rullista"
                detail := EdJoin(spec.Options)
            case "radio":
                kind := 3
                typeText := "Radioknappar"
                detail := EdJoin(spec.Options)
            default:
                kind := 1
                typeText := "Textfält"
                detail := ""
        }

        if (spec.Default != "")
            detail .= (detail = "" ? "" : "   ") "(standard: " spec.Default ")"

        items.Push({Label: spec.Name, Type: typeText, Detail: detail, Edit: true, Kind: kind
            , Name: spec.Name, Options: spec.Options, Default: spec.Default, Raw: ""})
    }

    for _, grp in GetSnippetChoiceGroups(body) {
        items.Push({Label: "(flera val)", Type: "Kryssrutor", Detail: EdJoin(grp.Options), Edit: true, Kind: 4
            , Name: "", Options: grp.Options, Default: "", Raw: grp.Raw})
    }

    pos := 1
    seen := Map()

    while p := RegExMatch(body, "\{\{@([^{}|:]+)(?::([^{}|]*))?\}\}", &m, pos) {
        if !seen.Has(m[0]) {
            seen[m[0]] := true
            gn := Trim(m[1])
            known := IsKnownGlobalName(gn)

            if known
                detail := (m[2] != "") ? ("format: " m[2]) : "fylls i automatiskt"
            else
                detail := "⚠ okänd - skapa den under Globala variabler"

            items.Push({Label: "@" gn, Type: "Global", Detail: detail, Edit: known, Kind: 6
                , Name: gn, Options: [], Default: "", Raw: m[0], Fmt: m[2]})
        }

        pos := p + StrLen(m[0])
    }

    for _, key in ["Tab", "Enter"] {
        n := 0
        RegExReplace(body, "i)\{" key "\}", "", &n)

        if (n > 0)
            items.Push({Label: "{" key "}", Type: "Tangent", Detail: "trycks " n " gång" (n = 1 ? "" : "er") " när snippeten skickas", Edit: false})
    }

    openCount := 0
    closeCount := 0
    StrReplace(body, "[[REPEAT]]", "", , &openCount)
    StrReplace(body, "[[/REPEAT]]", "", , &closeCount)

    if (openCount > 0 || closeCount > 0) {
        if (openCount != closeCount)
            detail := "⚠ [[REPEAT]] och [[/REPEAT]] måste finnas lika många gånger"
        else if (openCount > 1)
            detail := "⚠ bara det första blocket används (" openCount " finns)"
        else
            detail := "raderna i blocket upprepas per post"

        items.Push({Label: "[[REPEAT]]", Type: "Upprepa-block", Detail: detail, Edit: false})
    }

    if (EdFindBadLine(body) != "")
        items.Push({Label: "⚠", Type: "Fel", Detail: "en rad börjar med ## - ändra den innan du sparar", Edit: false})

    return items
}

; note != "" visar bara ett meddelande (ingen snippet vald / grupp vald)
EdFillVarList(body, note := "") {
    global gEd
    ed := gEd

    if (!IsObject(ed) || !ed.HasOwnProp("VarLv"))
        return

    ; try skyddar mot kaskadfel om editor-GUI:n hunnit forstoras
    ; (t.ex. efter fel-dialoger) medan anropenstar kover i koen
    try {
        lv := ed.VarLv
        ed.VarItems := (note = "") ? EdCollectVarItems(body) : []

        lv.Opt("-Redraw")
        lv.Delete()

        for _, it in ed.VarItems
            lv.Add("", it.Label, it.Type, it.Detail)

        lv.Opt("+Redraw")

        if (note != "")
            ed.VarHint.Text := note
        else if (ed.VarItems.Length = 0)
            ed.VarHint.Text := "Inga variabler - texten skickas precis som den står."
        else
            ed.VarHint.Text := "Dubbelklicka på en rad för att ändra den, t.ex. alternativen i en rullista."
    }
}

EdVarListDoubleClick(ctrl, row) {
    EdEditVarRow(row)
}

EdEditVarClicked(*) {
    global gEd

    if !IsObject(gEd)
        return

    row := gEd.VarLv.GetNext(0)

    if (row < 1) {
        ; bara en ändringsbar rad? ta den direkt
        only := 0
        cnt := 0

        for i, it in gEd.VarItems {
            if it.Edit {
                cnt += 1
                only := i
            }
        }

        if (cnt = 1) {
            row := only
        } else {
            EdMsg("Markera en variabel i listan först.", "Ändra variabel", "Iconi")
            return
        }
    }

    EdEditVarRow(row)
}

EdEditVarRow(row) {
    global gEd
    ed := gEd

    if (!IsObject(ed) || row < 1 || row > ed.VarItems.Length)
        return

    snip := EdGetSelItem()
    if (!IsObject(snip) || snip.Kind = "Group")
        return

    it := ed.VarItems[row]

    if !it.Edit {
        EdMsg("Den här raden ändras direkt i texten.", "Ändra variabel", "Iconi")
        return
    }

    if (it.Kind = 6)
        preset := {GlobalName: it.Name, Fmt: it.Fmt}
    else
        preset := {Name: it.Name, Def: it.Default, Opts: it.Options}

    newToken := ShowVariableWizard(ed.Gui, it.Kind, "", preset)

    if (!IsObject(gEd) || newToken = "")
        return

    body := snip.Body

    if (it.Kind >= 1 && it.Kind <= 3)
        body := EdReplaceVariableByName(body, it.Name, newToken)
    else
        body := StrReplace(body, it.Raw, newToken)

    if (body == snip.Body)
        return

    snip.Body := body

    ed.Loading := true
    ed.Body.Value := StrReplace(body, "`n", "`r`n")
    ed.Loading := false

    EdFillVarList(body)
    EdMarkDirty()
}

; Byter ut alla förekomster av variabeln (oavsett hur de är skrivna) mot den nya
EdReplaceVariableByName(body, name, newToken) {
    body := SanitizeForRegex(body)
    out := ""
    pos := 1

    while p := RegExMatch(body, "\{\{([^{}]+)\}\}", &m, pos) {
        out .= SubStr(body, pos, p - pos)

        spec := ParseSnippetVariableSpec(Trim(m[1]))
        out .= (spec.Name == name) ? newToken : m[0]

        pos := p + StrLen(m[0])
    }

    return out . SubStr(body, pos)
}

;==================================================
; Huvudfönstret: storleksändring
;==================================================
; Sparad klientstorlek (Snippets\window.ini), aldrig mindre än minsta storleken
; och aldrig större än skärmens arbetsyta.
GetSavedMainSize() {
    global MainW, MainH

    w := MainW
    h := MainH

    try {
        ini := GetWindowIniPath()
        sw := IniRead(ini, "Main", "W", "")
        sh := IniRead(ini, "Main", "H", "")

        if (RegExMatch(sw, "^\d+$") && RegExMatch(sh, "^\d+$")) {
            w := Max(MainW, sw + 0)
            h := Max(600, sh + 0)
        }

        MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
        s := A_ScreenDPI / 96
        maxW := Floor((r - l) / s) - 20
        maxH := Floor((b - t) / s) - 50

        if (maxW >= MainW)
            w := Min(w, maxW)
        if (maxH >= 600)
            h := Min(h, maxH)
    }

    return {W: w, H: h}
}

; Läser av alla kontrollers läge i grundlayouten och bestämmer hur de följer med:
;   AX/AY = hur stor del av den extra bredden/höjden kontrollen flyttas
;   AW/AH = hur stor del av den extra bredden/höjden kontrollen växer
; Allt räknas i riktiga pixlar (ControlGetPos/SetWindowPos) så att det stämmer i alla DPI-lägen.
InitMainAnchors(L) {
    global guiSnip, gMainAnchors, gMainBase, gPreviewPic, gPreviewEdit, gQueueLv, gHistChipHwnds, gUpdateDismissBtn
    global gTabButtons

    gMainAnchors := []
    gMainBase := 0

    if !IsObject(guiSnip)
        return

    s := A_ScreenDPI / 96
    WinGetClientPos(, , &cw, &ch, guiSnip.Hwnd)

    for hwnd, ctrl in guiSnip {
        if (IsObject(gPreviewPic) && hwnd = gPreviewPic.Hwnd)
            continue

        x := 0
        y := 0
        w := 0
        h := 0

        try ControlGetPos(&x, &y, &w, &h, hwnd)
        catch
            continue

        gx := x / s
        gy := y / s
        isLv := (ctrl.Type = "ListView")

        ax := 0
        ay := 0
        aw := 0
        ah := 0

        if (gy < L.HeadY - 2) {
            ; översta raderna: bara knapparna längst till höger (och uppdateringsknappen) följer högerkanten.
            ; Flikknapparna ligger också här men ska alltid hålla ihop raden - de flyter aldrig med högerkanten,
            ; annars hoppar de isär när fönstret ändrar storlek.
            if (IsMainTabButton(hwnd))
                ax := 0
            else if (gx >= L.RightTopX - 2)
                ax := 1
        } else if (gy >= L.BarTop - 2) {
            ; inställningsrad + statusrad följer nederkanten
            ay := 1
            if (gx >= L.RightBarX - 2)
                ax := 1
            else if (w / s > 600)
                aw := 1
        } else if (gx < L.C2X - 2) {
            ; kolumn 1: snippets
            aw := L.F1
            if isLv
                ah := 1
        } else if (gx < L.C3X - 2) {
            ; kolumn 2: historik (filterknapparna flyttas med men behåller sin bredd)
            ax := L.F1
            if !gHistChipHwnds.Has(hwnd)
                aw := 1 - L.F1
            if isLv
                ah := 1
        } else {
            ; kolumn 3: fast bredd, följer högerkanten. Förhandsvisning och kö delar på höjden.
            ax := 1

            if (gy < L.A1Y - 2) {
                if (IsObject(gPreviewEdit) && hwnd = gPreviewEdit.Hwnd)
                    ah := 0.5
            } else if (gy >= L.QToggleY - 2) {
                ay := 1
            } else if (IsObject(gQueueLv) && hwnd = gQueueLv.Hwnd) {
                ay := 0.5
                ah := 0.5
            } else {
                ay := 0.5
            }
        }

        gMainAnchors.Push({Hwnd: hwnd, X: x, Y: y, W: w, H: h, AX: ax, AY: ay, AW: aw, AH: ah})
    }

    gMainBase := {W: cw, H: ch}
}

MainGuiSize(guiObj, minMax, width, height) {
    global gMainAnchors, gMainBase, gPreviewBox, gPreviewEdit

    if (minMax = -1 || !IsObject(gMainBase) || gMainAnchors.Length = 0)
        return

    cw := 0
    ch := 0

    try WinGetClientPos(, , &cw, &ch, guiObj.Hwnd)
    catch
        return

    if (cw <= 0 || ch <= 0)
        return

    dW := cw - gMainBase.W
    dH := ch - gMainBase.H

    ; Flytta alla kontroller i ett svep (inget flimmer, inga halvfärdiga lägen)
    hdwp := DllCall("user32\BeginDeferWindowPos", "int", gMainAnchors.Length, "ptr")
    ok := hdwp ? true : false

    if ok {
        for _, a in gMainAnchors {
            hdwp := DllCall("user32\DeferWindowPos", "ptr", hdwp, "ptr", a.Hwnd, "ptr", 0
                , "int", Round(a.X + a.AX * dW), "int", Round(a.Y + a.AY * dH)
                , "int", Max(1, Round(a.W + a.AW * dW)), "int", Max(1, Round(a.H + a.AH * dH))
                , "uint", 0x14, "ptr")

            if !hdwp {
                ok := false
                break
            }
        }

        if ok
            DllCall("user32\EndDeferWindowPos", "ptr", hdwp)
    }

    if !ok {
        for _, a in gMainAnchors {
            DllCall("user32\SetWindowPos", "ptr", a.Hwnd, "ptr", 0
                , "int", Round(a.X + a.AX * dW), "int", Round(a.Y + a.AY * dH)
                , "int", Max(1, Round(a.W + a.AW * dW)), "int", Max(1, Round(a.H + a.AH * dH))
                , "uint", 0x14)
        }
    }

    ; Bildförhandsvisningen ritas i samma ruta som textfältet
    if (IsObject(gPreviewEdit) && IsObject(gPreviewBox)) {
        try {
            s := A_ScreenDPI / 96
            ControlGetPos(&px, &py, &pw, &ph, gPreviewEdit.Hwnd)
            gPreviewBox := {X: Round(px / s), Y: Round(py / s), W: Round(pw / s), H: Round(ph / s)}
        }
    }

    DllCall("user32\RedrawWindow", "ptr", guiObj.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x0185)
    SetTimer(MainAfterResize, -80)
}

; Körs strax efter att storleken ändrats: kolumnbredder och ev. bild i förhandsvisningen
MainAfterResize() {
    global guiSnip, gSnipLv, gHistoryLv, gQueueLv, gPreviewMode, gPreviewSource

    if !IsObject(guiSnip)
        return

    try {
        if IsObject(gSnipLv) {
            gSnipLv.GetPos(, , &lvW)
            gSnipLv.ModifyCol(1, Max(lvW - 25, 120))
        }

        if IsObject(gHistoryLv) {
            gHistoryLv.GetPos(, , &lvW)
            gHistoryLv.ModifyCol(4, Max(lvW - 30 - 82 - 70 - 26, 120))
        }

        if IsObject(gQueueLv) {
            gQueueLv.GetPos(, , &lvW)
            gQueueLv.ModifyCol(3, Max(lvW - 40 - 76 - 26, 120))
        }
    }

    if (gPreviewMode = "image") {
        try {
            if (gPreviewSource = "history")
                UpdateHistoryPreview()
            else if (gPreviewSource = "clipboard")
                UpdateClipboardPreview()
            else if (gPreviewSource = "queue")
                UpdateQueuePreview()
        }
    }
}

;==================================================
; Redigeraren: sök i fliken
;==================================================
EdSearchChanged(ctrl, *) {
    global gEd
    ed := gEd

    if !IsObject(ed)
        return

    ed.Filter := ctrl.Value
    EdRefreshList(ed.SelU, ed.SelC)

    ; ingen markering kvar? ta första träffen (helst en snippet, inte en grupprubrik)
    if (ed.SelU = 0 && ed.Rows.Length > 0 && Trim(ed.Filter) != "") {
        pick := 1

        for i, r in ed.Rows {
            if (r.C > 0 || ed.Tabs[r.T].Units[r.U].Kind != "Group") {
                pick := i
                break
            }
        }

        EdSelectRow(pick)
    }
}

EdClearFilter() {
    global gEd

    if (!IsObject(gEd) || !gEd.HasOwnProp("Search") || gEd.Filter = "")
        return

    gEd.Filter := ""
    gEd.Search.Value := ""
}

EdFocusSearch() {
    global gEd

    if (!IsObject(gEd) || !gEd.HasOwnProp("Search"))
        return

    try gEd.Search.Focus()
    try DllCall("user32\SendMessageW", "ptr", gEd.Search.Hwnd, "uint", 0x00B1, "ptr", 0, "ptr", -1)
}

;==================================================
; Ctrl+Alt+Shift+Space: hämta hem fönstren till skärmen där muspekaren är
;==================================================
CenterWindowOnMouseMonitor(hwnd, allowResize := false) {
    try {
        if (WinGetMinMax(hwnd) != 0)
            WinRestore(hwnd)

        CoordMode "Mouse", "Screen"
        MouseGetPos(&mx, &my)

        l := 0
        t := 0
        r := A_ScreenWidth
        b := A_ScreenHeight
        MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)

        Loop MonitorGetCount() {
            MonitorGet(A_Index, &ml, &mt, &mr, &mb)

            if (mx >= ml && mx < mr && my >= mt && my < mb) {
                MonitorGetWorkArea(A_Index, &l, &t, &r, &b)
                break
            }
        }

        WinGetPos(, , &w, &h, hwnd)

        if allowResize {
            w := Min(w, r - l)
            h := Min(h, b - t)
        }

        x := l + Max(0, (r - l - w) // 2)
        y := t + Max(0, (b - t - h) // 2)

        WinMove(x, y, w, h, hwnd)
    }
}

CenterMainGui() {
    global guiSnip, guiCmdCreator, gEd

    ShowSnippetMenu()

    if !IsObject(guiSnip)
        return

    CenterWindowOnMouseMonitor(guiSnip.Hwnd, true)
    SaveGuiPosition(guiSnip, "Main")

    if IsObject(guiCmdCreator) {
        CenterWindowOnMouseMonitor(guiCmdCreator.Hwnd)
        SaveGuiPosition(guiCmdCreator, "CmdCreator")
    }

    if IsObject(gEd) {
        CenterWindowOnMouseMonitor(gEd.Gui.Hwnd)
        SaveGuiPosition(gEd.Gui, "Editor")
    }

    SetTimer(ActivateAndFocusMainGui.Bind(guiSnip.Hwnd), -10)
}

; Byter aktiv flik i redigeraren utan att bygga om listan (används när man väljer en sökträff)
EdSetTabQuiet(idx) {
    global gEd
    ed := gEd

    if (idx = ed.TabIdx || idx < 1 || idx > ed.Tabs.Length)
        return

    ed.TabIdx := idx
    tab := ed.Tabs[idx]

    if !tab.Loaded {
        EdParseTabFile(tab)
        tab.Loaded := true
    }

    try ed.TabDdl.Choose(idx)
}

EdSearchLabel(tab, grp, item) {
    t := Trim(item.Title)
    if (t = "")
        t := "(namnlös)"

    label := tab.Title " › "
    if IsObject(grp)
        label .= Trim(grp.Title) " › "

    return label t
}

EdCurrentRowLabel(item) {
    global gEd
    ed := gEd

    if (ed.HasOwnProp("Filter") && Trim(ed.Filter) != "") {
        tab := ed.Tabs[ed.TabIdx]
        grp := (ed.SelC > 0) ? tab.Units[ed.SelU] : 0
        return EdSearchLabel(tab, grp, item)
    }

    return EdRowText(item, ed.SelC > 0)
}

;==================================================
; Text + bilder i samma urklipp (HTML + RTF + vanlig text)
;   HTML (bilder som inbäddad PNG) läses av t.ex. Teams, Outlook, webbläsare.
;   RTF (PNG-bild i dokumentet) är reserv för Word/WordPad-liknande program.
;   Vanlig text (utan bilder) är reserv för program som bara tar text.
;==================================================
ShowQuickTip(text, ms := 1800) {
    ToolTip(text)
    SetTimer(() => ToolTip(), -ms)
}

DescribeRichResult(res) {
    out := res.Texts " text" (res.Texts = 1 ? "" : "er") " + " res.Images " bild" (res.Images = 1 ? "" : "er")
    if (res.Failed > 0)
        out .= " (" res.Failed " bild" (res.Failed = 1 ? "" : "er") " kunde inte läsas)"
    return out
}

; Läser en bild (bmp/png/jpg ...) och returnerar den som PNG: {Buf, W, H}, eller 0
LoadImageAsPng(path) {
    if (path = "" || !FileExist(path))
        return 0

    InitGdip()

    bmp := 0
    if (DllCall("gdiplus\GdipCreateBitmapFromFile", "wstr", path, "ptr*", &bmp) != 0 || !bmp)
        return 0

    w := 0
    h := 0
    DllCall("gdiplus\GdipGetImageWidth", "ptr", bmp, "uint*", &w)
    DllCall("gdiplus\GdipGetImageHeight", "ptr", bmp, "uint*", &h)

    clsid := Buffer(16, 0)
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)

    tmp := A_Temp "\snippetverktyg_" A_TickCount "_" Random(1000, 9999) ".png"
    st := DllCall("gdiplus\GdipSaveImageToFile", "ptr", bmp, "wstr", tmp, "ptr", clsid, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)

    if (st != 0 || !FileExist(tmp))
        return 0

    buf := 0
    try buf := FileRead(tmp, "RAW")
    try FileDelete(tmp)

    if (!IsObject(buf) || buf.Size = 0 || w = 0 || h = 0)
        return 0

    return {Buf: buf, W: w, H: h}
}

; flags: 0x40000001 = base64 utan radbrytningar, 0x4000000C = hex utan radbrytningar
BinaryToString(buf, flags) {
    n := 0
    if !DllCall("crypt32\CryptBinaryToStringW", "ptr", buf, "uint", buf.Size, "uint", flags, "ptr", 0, "uint*", &n)
        return ""

    out := Buffer(n * 2, 0)
    if !DllCall("crypt32\CryptBinaryToStringW", "ptr", buf, "uint", buf.Size, "uint", flags, "ptr", out, "uint*", &n)
        return ""

    return StrGet(out, n, "UTF-16")
}

HtmlEscapeText(t) {
    t := StrReplace(t, "&", "&amp;")
    t := StrReplace(t, "<", "&lt;")
    t := StrReplace(t, ">", "&gt;")
    t := StrReplace(t, '"', "&quot;")
    t := StrReplace(t, "`t", "&nbsp;&nbsp;&nbsp;&nbsp;")
    t := StrReplace(t, "  ", " &nbsp;")
    t := StrReplace(t, "`n", "<br>")
    return t
}

RtfEscapeText(t) {
    out := ""

    Loop Parse, t {
        ch := A_LoopField
        c := Ord(ch)

        if (ch = "\")
            out .= "\\"
        else if (ch = "{")
            out .= "\{"
        else if (ch = "}")
            out .= "\}"
        else if (ch = "`n")
            out .= "\par "
        else if (ch = "`t")
            out .= "\tab "
        else if (ch = "`r")
            continue
        else if (c > 127)
            out .= "\u" (c > 32767 ? c - 65536 : c) "?"
        else
            out .= ch
    }

    return out
}

Utf8Len(s) {
    return StrPut(s, "UTF-8") - 1
}

; Bygger CF_HTML ("HTML Format") med korrekta byte-offsets
MakeCfHtml(fragment) {
    pre := "<html><body>`r`n<!--StartFragment-->"
    post := "<!--EndFragment-->`r`n</body></html>"
    tpl := "Version:0.9`r`nStartHTML:{:010}`r`nEndHTML:{:010}`r`nStartFragment:{:010}`r`nEndFragment:{:010}`r`n"

    startHtml := StrLen(Format(tpl, 0, 0, 0, 0))
    startFrag := startHtml + Utf8Len(pre)
    endFrag := startFrag + Utf8Len(fragment)
    endHtml := endFrag + Utf8Len(post)

    return Format(tpl, startHtml, endHtml, startFrag, endFrag) pre fragment post
}

StringToBuffer(s, enc) {
    chars := StrPut(s, enc)
    buf := Buffer(chars * ((enc = "UTF-16") ? 2 : 1), 0)
    StrPut(s, buf, enc)
    return buf
}

; Sätter flera format i urklipp på en gång. formats: [{Fmt, Buf}, ...]
SetClipboardFormats(formats) {
    global gIgnoreClipboardChange, gIgnoreClipboardUntil

    ok := false
    gIgnoreClipboardChange := true

    try {
        opened := false
        Loop 10 {
            if DllCall("user32\OpenClipboard", "ptr", A_ScriptHwnd, "int") {
                opened := true
                break
            }
            Sleep 25
        }

        if opened {
            try {
                DllCall("user32\EmptyClipboard")

                for _, f in formats {
                    hMem := DllCall("kernel32\GlobalAlloc", "uint", 0x2, "uptr", f.Buf.Size, "ptr")
                    if !hMem
                        continue

                    p := DllCall("kernel32\GlobalLock", "ptr", hMem, "ptr")
                    DllCall("kernel32\RtlMoveMemory", "ptr", p, "ptr", f.Buf, "uptr", f.Buf.Size)
                    DllCall("kernel32\GlobalUnlock", "ptr", hMem)

                    if DllCall("user32\SetClipboardData", "uint", f.Fmt, "ptr", hMem, "ptr")
                        ok := true
                    else
                        DllCall("kernel32\GlobalFree", "ptr", hMem)
                }
            } finally {
                DllCall("user32\CloseClipboard")
            }
        }

        Sleep 30
    } finally {
        gIgnoreClipboardUntil := A_TickCount + 300
        gIgnoreClipboardChange := false
    }

    return ok
}

; parts: [{Kind: "text", Text, Source} | {Kind: "image", Path}] i den ordning de ska komma
; Returnerar {Ok, Error, Texts, Images, Failed}
SetRichClipboard(parts) {
    html := ""
    rtf := ""
    plain := ""
    texts := 0
    images := 0
    failed := 0

    for _, p in parts {
        if (p.Kind = "text") {
            t := (p.Source = "snippet") ? KeyTokensToChars(p.Text) : p.Text
            t := StrReplace(StrReplace(t, "`r`n", "`n"), "`r", "`n")

            if (Trim(t, " `t`n") = "")
                continue

            texts += 1
            html .= "<div>" HtmlEscapeText(t) "</div>"
            rtf .= RtfEscapeText(t) "\par "
            plain .= ((plain = "") ? "" : "`r`n") StrReplace(t, "`n", "`r`n")
        } else {
            png := LoadImageAsPng(p.Path)

            if !IsObject(png) {
                failed += 1
                continue
            }

            images += 1
            html .= '<div><img src="data:image/png;base64,' BinaryToString(png.Buf, 0x40000001)
                . '" width="' png.W '" height="' png.H '"></div>'
            rtf .= "{\pict\pngblip\picw" png.W "\pich" png.H "\picwgoal" (png.W * 15) "\pichgoal" (png.H * 15)
                . " " BinaryToString(png.Buf, 0x4000000C) "}\par "
        }
    }

    res := {Ok: false, Error: "", Texts: texts, Images: images, Failed: failed}

    if (texts + images = 0) {
        res.Error := (failed > 0) ? "Bilderna i kön kunde inte läsas (förhandsbilden kan ha rensats bort)." : "Det fanns inget att kopiera."
        return res
    }

    rtfDoc := "{\rtf1\ansi\deff0{\fonttbl{\f0\fswiss Segoe UI;}}\f0\fs20 " rtf "}"

    formats := []
    if (plain != "")
        formats.Push({Fmt: 13, Buf: StringToBuffer(plain, "UTF-16")})
    formats.Push({Fmt: DllCall("user32\RegisterClipboardFormatW", "wstr", "HTML Format", "uint"), Buf: StringToBuffer(MakeCfHtml(html), "UTF-8")})
    formats.Push({Fmt: DllCall("user32\RegisterClipboardFormatW", "wstr", "Rich Text Format", "uint"), Buf: StringToBuffer(rtfDoc, "UTF-8")})

    if !SetClipboardFormats(formats) {
        res.Error := "Kunde inte skriva till urklipp (det kan vara låst av ett annat program)."
        return res
    }

    res.Ok := true
    return res
}

; Klistrar in text + bilder som ett meddelande och återställer sedan urklippet
PasteRichParts(parts) {
    oldClip := ClipboardAll()

    res := SetRichClipboard(parts)
    if !res.Ok {
        ShowMsg res.Error
        return
    }

    WaitForModifiersReleased()
    EnsureTargetWindowActive()

    if !DoNormalDelayClick() {
        SetClipboardAnySilently(oldClip, false)
        return
    }

    Sleep 40
    Send "^v"
    ; program med bilder läser urklippet lite senare - vänta innan det återställs
    Sleep(res.Images > 0 ? 800 : 250)
    SetClipboardAnySilently(oldClip, false)
}

;==================================================
; Uppdateringskoll mot GitHub
;==================================================
; Kollar GitHub API efter senaste release i UpdateCheckRepo. Hittas en nyare
; version an AppVersion visas en gul "Uppdatering tillgänglig"-knapp uppe till
; höger (klick = öppna releases-sidan, högerklick = dölj för sessionen).
; Anonym anrop funkar bara när repot är publikt; om repot är privat kan en
; GitHub-token med klasiskt PAT-lasrättighet läggas i Snippets\update_token.txt
; (en rad). Allt gar tyst - ingen felruta om kollen misslyckas.
CheckForUpdate() {
    global AppVersion, UpdateCheckRepo, gUpdateLatestVer, SnipDir
    global gUpdateBannerBtn, gUpdateDismissed, UpdDiag := ""

    UpdLog("start AppVersion=" AppVersion)
    tmp := ""
    try {
        api := "https://api.github.com/repos/" UpdateCheckRepo "/releases/latest"

        ; 1) anonym koll (public repo)
        tmp := TryFetchLatestRelease(api, "")
        UpdLog("anonym " (tmp != "" ? "OK" : "MISSLYCKAD"))

        ; 2) vid misslyckande: lokal token-fil (privat repo)
        if (tmp = "") {
            tok := ""
            try tok := Trim(FileRead(SnipDir "\update_token.txt", "UTF-8"))
            if (tok != "") {
                if InStr(tok, "`n") || InStr(tok, "`r")   ; hela filen las in - ta forsta raden
                    tok := Trim(StrSplit(tok, "`n")[1])
                if (tok != "")
                    tmp := TryFetchLatestRelease(api, tok)
                UpdLog("token " (tmp != "" ? "OK" : "MISSLYCKAD"))
            } else {
                UpdLog("ingen token-fil")
            }
        }

        if (tmp = "") {
            UpdLog("avslutar: ingen data")
            return
        }

        latest := ""
        try {
            body := FileRead(tmp, "UTF-8")
            if RegExMatch(SanitizeForRegex(body), '"tag_name"\s*:\s*"v?([^"]+)"', &m)
                latest := Trim(m[1])
        }
        UpdLog("latest=" latest)

        if (latest != "" && IsVersionNewer(latest, AppVersion)) {
            gUpdateLatestVer := latest
            gUpdateDismissed := false
            ShowUpdateBanner()
            UpdLog("banner visad (newer)")
        } else {
            UpdLog("banner EJ visad (newer=" IsVersionNewer(latest, AppVersion) ")")
        }
    }
    catch as e {
        UpdLog("CATCH: " e.Message " line " e.Line)
        ; tyst - uppdateringskollen far aldig krascha programmet
    }
    if (tmp != "") {
        try FileDelete(tmp)
    }
}

; Diagnostik for uppdateringskollen - samlas i minnet, visas som TrayTip vid fel.
UpdLog(msg) {
    global UpdDiag
    UpdDiag .= A_Now " " msg "`n"
}

TryFetchLatestRelease(apiUrl, token) {
    tmp := A_Temp "\autogui_release_check.json"

    try {
        Download2(apiUrl, tmp, (token != "") ? ("Authorization: Bearer " token) : "")
    } catch {
        return ""
    }

    return tmp
}

; Download() i AutoHotkey v2 har ingen headers-parameter - har en tunn
; wrapper som laddar ner via WinHTTP istallet (sa at vi kan skicka
; Authorization-headern for privata repot).
Download2(url, filepath, headers := "") {
    wh := DllCall("winhttp\WinHttpOpen", "wstr", "AutoGui", "uint", 1, "wstr", "", "wstr", "", "uint", 0, "ptr")
    if !wh
        throw Error("WinHttpOpen fail")

    try {
        host := url
        if RegExMatch(url, "^https?://([^/]+)(.*)$", &m) {
            host := m[1]
            path := m[2]
        } else {
            path := "/"
        }

        port := 443
        secure := true
        if InStr(url, "http://") = 1 {
            port := 80
            secure := false
        }

        conn := DllCall("winhttp\WinHttpConnect", "ptr", wh, "wstr", host, "uint", port, "uint", 0, "ptr")
        if !conn
            throw Error("WinHttpConnect fail")

        req := DllCall("winhttp\WinHttpOpenRequest", "ptr", conn, "wstr", "GET", "wstr", path
            , "wstr", "HTTP/1.1", "wstr", "", "wstr", "", "uint", secure ? 0x00800000 : 0, "ptr")
        if !req
            throw Error("WinHttpOpenRequest fail")

        if (headers != "")
            DllCall("winhttp\WinHttpAddRequestHeaders", "ptr", req, "wstr", headers, "uint", -1, "uint", 0x20000000)

        if !DllCall("winhttp\WinHttpSendRequest", "ptr", req, "wstr", "", "uint", 0, "ptr", 0, "uint", 0, "uint", 0, "ptr", 0, "int")
            throw Error("WinHttpSendRequest fail")

        if !DllCall("winhttp\WinHttpReceiveResponse", "ptr", req, "ptr", 0, "int")
            throw Error("WinHttpReceiveResponse fail")

        status := 0
        size := 4
        ; 19 = STATUS_CODE | 0x20000000 (FLAG_NUMBER) => statuskoden las som uint
        DllCall("winhttp\WinHttpQueryHeaders", "ptr", req, "uint", 0x20000013, "uint", 0, "uint*", &status, "uint*", &size, "ptr", 0)
        if (status != 200)
            throw Error("HTTP " status)

        data := ""
        loop {
            avail := 0
            DllCall("winhttp\WinHttpQueryDataAvailable", "ptr", req, "uint*", &avail, "int")
            if (avail <= 0)
                break
            buf := Buffer(avail)
            read := 0
            DllCall("winhttp\WinHttpReadData", "ptr", req, "ptr", buf, "uint", avail, "uint*", &read, "int")
            data .= StrGet(buf, read, "UTF-8")
        }

        ; skriv utan BOM (vanlig FileAppend ger BOM pa vissa system)
        f := FileOpen(filepath, "w", "UTF-8-RAW")
        f.Write(data)
        f.Close()
    } finally {
        if IsSet(req) {
            DllCall("winhttp\WinHttpCloseHandle", "ptr", req)
        }
        if IsSet(conn) {
            DllCall("winhttp\WinHttpCloseHandle", "ptr", conn)
        }
        DllCall("winhttp\WinHttpCloseHandle", "ptr", wh)
    }
}

;true om "a" ar en nyare release-version an "b" (punktsvis, beta => a = pre-release)
IsVersionNewer(a, b) {
    pa := ParseVerParts(a)
    pb := ParseVerParts(b)

    for i, part in pa {
        other := (i <= pb.Length) ? pb[i] : 0
        if (part.Cmp < other.Cmp)
            return false
        if (part.Cmp > other.Cmp)
            return true
    }

    ; lika siffror: pre-release (beta/rc) raknar som aldre an riktig release
    if (pa.Length >= 1 && pb.Length >= 1) {
        aPre := pa[pa.Length].Pre
        bPre := pb[pb.Length].Pre
        if (aPre != "" && bPre = "")
            return false
        if (aPre = "" && bPre != "")
            return true
        if (aPre != "" && bPre != "")
            return (StrCompare(aPre, bPre, false) > 0)
    }

    return false
}

; "1.2.0" / "1.2.0-beta2" => [{Cmp:1,Pre:""},{Cmp:2,Pre:""},{Cmp:0,Pre:"beta2"}]
ParseVerParts(v) {
    parts := []
    pre := ""

    if RegExMatch(v, "^(.+?)[-+]([A-Za-z][A-Za-z0-9.]*)$", &m) {
        v := m[1]
        pre := m[2]
    }

    for _, seg in StrSplit(v, ".") {
        seg := Trim(seg)
        n := 0
        if RegExMatch(seg, "^(\d+)", &num)
            n := num[1] + 0
        parts.Push({Cmp: n, Pre: pre})
    }

    if (parts.Length = 0)
        parts.Push({Cmp: 0, Pre: pre})

    return parts
}

UpdateBannerClicked(*) {
    Run('https://github.com/' UpdateCheckRepo '/releases/latest')
}

UpdateBannerDismiss(*) {
    global gUpdateDismissed, gUpdateLatestVer
    gUpdateDismissed := true
    ; Spara dold-status för idag så bannern inte kommer tillbaka förrän nästa dag
    try {
        f := SnipDir "\update_dismissed.txt"
        if FileExist(f)
            FileDelete(f)
        FileAppend(SubStr(A_Now, 1, 8) "|" gUpdateLatestVer, f, "UTF-8")
    }
    ShowUpdateBanner()
}

; true om bannern för just denna version redan doldes idag
IsUpdateDismissedToday(ver) {
    f := SnipDir "\update_dismissed.txt"
    if !FileExist(f)
        return false
    line := ""
    try line := Trim(FileRead(f, "UTF-8"))
    parts := StrSplit(line, "|")
    return (parts.Length >= 2 && parts[1] = SubStr(A_Now, 1, 8) && parts[2] = ver)
}

ShowUpdateBanner() {
    global gUpdateBannerBtn, gUpdateDismissed, gUpdateLatestVer, gMainBase, gUpdateDismissBtn

    if !IsObject(gUpdateBannerBtn)
        return

    show := (gUpdateLatestVer != "" && !gUpdateDismissed && !IsUpdateDismissedToday(gUpdateLatestVer))
    try gUpdateBannerBtn.Visible := show
    try gUpdateBannerBtn.Text := "Uppdatering " gUpdateLatestVer
    try gUpdateDismissBtn.Visible := show
    try UpdLog("ShowUpdateBanner show=" show " btn=" IsObject(gUpdateBannerBtn) " latest=" gUpdateLatestVer)

}

; Visar banderollen direkt om en tidigare koll redan hittat en ny version
; (bygger man om guiet, t.ex. efter tabbbyte).
ShowUpdateBannerIfKnown() {
    global gUpdateLatestVer
    if (gUpdateLatestVer != "")
        ShowUpdateBanner()
}
