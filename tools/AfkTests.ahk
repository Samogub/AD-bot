#Requires AutoHotkey v2.0
#Include ..\afk_zone.ahk
cfg := Map("afkZone","0","fightOnly","0","xdim","0","speed","0","raid","0","bossRush","0","quests","0")
raidDoneKey:="", RAID_WINDOW:=10, speedDue:="", brOff:=false, brDue:=0, fightSince:=0
minutes:=25, remaining:=2100, GAME:="test", running:=true, clicks:=[], scene:="menu", SCR_W:=1920
BR_MENU_CLOSE:=[1497,201], UPDATE_LOGS_X:=[0,0], reset:=false, count:=0, goalNow:="none"
RaidHourOk(h) => true
RaidHour() => 10
RaidKey() => "current"
RaidMin() => minutes
RaidLeft() => remaining
StopSec() => 3450
SafeBanned(m) => false
XdimNearReset() => reset
RunButtonSeen() => false
FindImg(name, &x, &y, *) => name="dimension.png" && scene="menu"
OcrRegion(b) => "AFK for Gems/Raid Token"
WinActive(*) => true
SeePlay(&x,&y) => false
PixelGetColor(*) => 0x111111
PixelSearch(&x,&y,l,t,r,b,c,tol) => scene="zone" || (scene="partial" && c!=0xFFFFFF)
ClickXY(x,y) => clicks.Push(x "," y)
ClickImg(*) => 0
ParkMouse() => 0
ClaimQuests() => false
SetStatus(*) => 0
Log(*) => 0
PickTarget(&why) => goalNow
Check(ok,name) {
    global count
    if !ok
        throw Error(name)
    count++
}
Check(!AfkIdle("none"),"off")
cfg["afkZone"]:="1"
Check(AfkIdle("none"),"idle")
for mode in ["dungeon","speed","bossrush","infinity"]
    Check(!AfkIdle(mode),mode)
cfg["raid"]:="1"
Check(AfkIdle("raid"),"raid only waiting")
minutes:=4
Check(!AfkIdle("raid"),"raid open")
raidDoneKey:="current"
Check(AfkIdle("raid"),"already done")
remaining:=350
Check(AfkIdle("raid"),"short gap before raid")
remaining:=220
Check(!AfkIdle("raid"),"claim before raid")
cfg["raid"]:="0", cfg["speed"]:="1", speedDue:=DateAdd(A_Now,60,"Seconds")
Check(!AfkIdle("none"),"speed soon")
speedDue:=DateAdd(A_Now,120,"Seconds")
Check(AfkIdle("none"),"two minutes until speed")
cfg["raid"]:="1", remaining:=350
Check(AfkIdle("raid"),"raid and speed waiting")
cfg["raid"]:="0", cfg["speed"]:="0", cfg["bossRush"]:="1", brDue:=A_TickCount+50000
Check(!AfkIdle("none"),"boss soon")
cfg["bossRush"]:="0", cfg["xdim"]:="1", reset:=true
Check(!AfkIdle("none"),"extreme reset")
cfg["xdim"]:="0", cfg["speed"]:="1", speedDue:=DateAdd(A_Now,120,"Seconds")
Check(AfkEnter("none") && clicks.Length=1 && clicks[1]="1360,318","card")
scene:="partial"
Check(!AfkScreen(),"missing label")
scene:="zone"
Check(AfkWait("none") && clicks.Length=1,"stay")
Sleep 1100
Check(AfkWait("speed") && clicks.Length=2 && clicks[2]="954,880","claim")
Sleep 1100
Check(AfkWait("speed") && clicks.Length=2,"no duplicate")
FileAppend(count " AFK tests PASS","*")
