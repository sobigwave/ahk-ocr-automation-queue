#Requires AutoHotkey v2.0
#SingleInstance Ignore
;@Ahk2Exe-SetVersion 2.0.0.0
;@Ahk2Exe-SetName 天使坩埚宏
;@Ahk2Exe-SetDescription 中文 OCR 自动化队列
;@Ahk2Exe-AddResource Lib\LICENSE-OCR.txt, OCR_LICENSE
#ErrorStdOut UTF-8
#Include Lib\OCR.ahk
#Include Core\Conditions.ahk
#Include Core\Steps.ahk
#Include Core\Config.ahk
#Include Core\OcrService.ahk
#Include Core\Engine.ahk
#Include Core\Logger.ahk
#Include UI\RegionPicker.ahk
#Include UI\Overlay.ahk
#Include UI\ConditionEditor.ahk
#Include UI\StepEditor.ahk
#Include UI\MainWindow.ahk
#Include Tests\SelfTest.ahk
SetWorkingDir A_ScriptDir
CoordMode 'Mouse','Screen'
CoordMode 'Pixel','Screen'
Thread 'Interrupt',0
if A_Args.Length && A_Args[1]='--self-test' {
    try {
        SelfTest()
        ExitApp 0
    } catch as ex {
        FileAppend 'FAIL ' ex.Message ' ' ex.Extra '`n' ex.Stack,'**','UTF-8'
        ExitApp 1
    }
}
app := MacroApp()
