; AFK is lobby downtime only. PickTarget also returns "raid" while waiting for the next hour.
afkSince := 0
AfkIdle(goal, margin := 75) {
    if cfg["afkZone"] != "1" || (goal != "none" && goal != "raid") || cfg["fightOnly"] = "1"
        return false
    if cfg["xdim"] = "1" && XdimNearReset()
        return false
    if cfg["raid"] = "1" && !SafeBanned("raid") {
        if RaidHourOk(RaidHour()) && RaidMin() < RAID_WINDOW && raidDoneKey != RaidKey()
            return false
        if RaidLeft() <= 3600 - StopSec() + margin
            return false
    }
    if cfg["speed"] = "1" && speedDue && !SafeBanned("speed") {
        left := DateDiff(speedDue, A_Now, "Seconds")
        if left > 0 && left <= margin
            return false
    }
    if cfg["bossRush"] = "1" && !brOff && !SafeBanned("bossrush") && brDue - A_TickCount <= margin * 1000
        return false
    return true
}

AfkMenu() => FindImg("dimension.png", &x, &y, 260, 880, 620, 990)
    || FindImg("raid_mode.png", &x, &y, 0, 860, SCR_W, 1000)

AfkEnter(goal) {
    global afkSince
    static checkAt := 0, retryAt := 0
    if !AfkIdle(goal, 0) || !WinActive(GAME)
        return false
    if A_TickCount < checkAt
        return true
    checkAt := A_TickCount + 1500
    if RunButtonSeen()
        return false
    ; Use the same CLAIM window for entry and exit to avoid bouncing back into AFK.
    if !AfkIdle(goal) {
        SetStatus("AFK Zone: next run soon, staying in the lobby")
        return true
    }
    if FindImg("update_logs.png", &x, &y, 200, 150, 900, 520) {
        ClickXY(x + UPDATE_LOGS_X[1], y + UPDATE_LOGS_X[2])
        ParkMouse()
        return true
    }
    if A_TickCount < retryAt {
        SetStatus("AFK Zone: waiting to retry")
        return true
    }
    if AfkMenu() {
        ; Check the actual card label. A seasonal menu can put another mode in this slot.
        label := OcrRegion([1340, 314, 205, 80])
        if !running || !WinActive(GAME) || !AfkMenu() || !AfkIdle(PickTarget(&reason))
            return true
        if !RegExMatch(label, "i)\bAFK\b|Gems\s*/?\s*Raid\s*Token") {
            Log("AFK Zone: cannot confirm the top card, retry in 30 s")
            retryAt := A_TickCount + 30000
            ClickXY(BR_MENU_CLOSE[1], BR_MENU_CLOSE[2])
        } else {
            Log("AFK Zone: opening the AFK for Gems/Raid Token card")
            ClickXY(1360, 318)
            afkSince := A_TickCount
            SetStatus("AFK Zone: entering")
        }
        ParkMouse()
        return true
    }
    if !SeePlay(&x, &y)
        return false
    if cfg["quests"] = "1" && ClaimQuests()
        return true
    if running && WinActive(GAME) && AfkIdle(PickTarget(&reason)) {
        SetStatus("AFK Zone: opening PLAY")
        ClickImg("play.png", x, y)
        ParkMouse()
    }
    return true
}

; Full AFK screen: dark background, red title, gold countdown and a white
; label on a coral CLAIM button. Do not depend on currency, VIP or event art.
AfkScreen() {
    for x in [450, 1460] {
        c := Integer(PixelGetColor(x, 430))
        if (c & 255) > 40 || ((c >> 8) & 255) > 40 || ((c >> 16) & 255) > 40
            return false
    }
    return PixelSearch(&px, &py, 660, 166, 900, 245, 0xFF6868, 32)
        && PixelSearch(&px, &py, 803, 332, 1116, 436, 0xFFD58C, 33)
        && PixelSearch(&px, &py, 781, 823, 806, 925, 0xFF6868, 34)
        && PixelSearch(&px, &py, 1102, 823, 1128, 925, 0xFF6868, 34)
        && PixelSearch(&px, &py, 824, 835, 1072, 920, 0xFFFFFF, 35)
}

AfkWait(goal) {
    global afkSince, progressAt, unknownSince, watchStep
    static nextCheck := 0, claimAt := 0
    if !afkSince && (cfg["afkZone"] != "1" || fightSince)
        return false
    if A_TickCount < nextCheck
        return afkSince != 0
    nextCheck := A_TickCount + (afkSince ? 1000 : 2000)
    if !AfkScreen() {
        ; A teleport can briefly show the previous menu. Release the scheduler
        ; after a bounded wait even if entering the room failed.
        if afkSince && A_TickCount - Max(afkSince, claimAt) < 12000
            return true
        afkSince := 0, claimAt := 0
        return false
    }
    if !afkSince
        afkSince := A_TickCount
    progressAt := A_TickCount, unknownSince := 0, watchStep := 0
    if !AfkIdle(goal) || claimAt {
        if (!claimAt || A_TickCount - claimAt >= 12000) && running && WinActive(GAME) {
            SetStatus("AFK Zone: claiming rewards and returning to the lobby")
            Log("AFK Zone: CLAIM for " goal)
            ClickXY(954, 880)
            claimAt := A_TickCount
            ParkMouse()
        }
        return true
    }
    SetStatus("AFK Zone: waiting for the next run")
    return true
}
