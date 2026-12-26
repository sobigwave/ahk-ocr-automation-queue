#Requires AutoHotkey v2.0
#ErrorStdOut UTF-8
SetWorkingDir A_ScriptDir
SplitPath A_AhkPath,,&bin
compiler := bin '\..\Compiler\Ahk2Exe.exe'
base := bin '\AutoHotkey64.exe'
try {
    if !FileExist(compiler) || !FileExist(base)
        throw Error('请安装 AutoHotkey v2 64 位及 Ahk2Exe 编译器')
    out := A_ScriptDir '\天使坩埚宏-V2.exe'
    result := RunWait(Format('"{}" /in "{}\Main.ahk" /out "{}" /base "{}" /silent',compiler,A_ScriptDir,out,base),A_ScriptDir,'Hide')
    if result || !FileExist(out)
        throw Error('编译失败，退出码 ' result)
    if A_Args.Length && A_Args[1]='--test' {
        if RunWait('"' out '" --self-test',A_ScriptDir,'Hide')
            throw Error('编译版自检失败')
    }
    if !A_Args.Length
        MsgBox '已生成 ' out
    ExitApp 0
} catch as err {
    if !A_Args.Length
        MsgBox err.Message
    else
        FileAppend err.Message,'**','UTF-8'
    ExitApp 1
}
