Check(ok,message) {
    if !ok
        throw Error(message)
}
class TestIO {
    hits := 0
    raw := '力量暴击'
    Perform(s) => this.hits++
    Read(s,cancel) => this.raw
}
SelfTest() {
    path := A_Temp '\angel-queue-' DllCall('GetCurrentProcessId') '.ini'
    sample := path '.png'
    try {
        FileInstall 'Tests\sample.png',sample,1
        svc := OcrService(), s := Steps.New('ocr')
        DllCall('QueryPerformanceFrequency','int64*',&freq:=0)
        loop 3 {
            DllCall('QueryPerformanceCounter','int64*',&start:=0)
            result := svc.Read(s,()=>false,sample)
            DllCall('QueryPerformanceCounter','int64*',&finish:=0)
            FileAppend result ' ' Round((finish-start)*1000/freq,2) 'ms`n','*','UTF-8'
            Check(InStr(Conditions.Clean(result),'力量暴击伤害'),'中文样图')
        }
        s.nodes := [{parent:0,kind:2,text:'',active:1},{parent:1,kind:1,text:'',active:1},
            {parent:2,kind:3,text:'力量',active:1},{parent:2,kind:3,text:'暴击',active:1},
            {parent:1,kind:1,text:'',active:1},{parent:5,kind:3,text:'伤害',active:1},
            {parent:5,kind:4,text:'敏捷',active:1}]
        for pair in [['力 量`n暴击',1],['伤害敏捷',0],['力量',0],['伤害',1],['',0]]
            Check(Conditions.Check(s,pair[1]).ok=pair[2],'条件组合')
        inv := Steps.New('ocr'), inv.nodes[2].kind := 4
        Check(!Conditions.Check(inv,'  `n').ok,'空白不得满足否定条件')
        p := Profiles.Defaults(), p.steps := [s,Steps.New('click'),Steps.New('key')]
        p.steps[3].key := '^c', p.steps[2].name := ' 中文 %20 "测试" '
        Profiles.Save(p,path)
        p2 := Profiles.Load(path)
        Check(p2.steps[2].name==p.steps[2].name && p2.steps[3].key='^c' && Conditions.Check(p2.steps[1],'伤害').ok,'配置往返')
        Profiles.Save(p2,path)
        Check(FileExist(path '.bak'),'配置备份')
        FileDelete path
        FileAppend '[App]`nVersion=1`nSteps=1`nLoops=10`nStartKey=F8`nStopKey=F7`n[Step1]`ntype=ocr`nname=旧%20配置`nNodes=2`n[Step1-Node1]`nparent=0`nkind=1`n[Step1-Node2]`nparent=1`nkind=3`ntext=力量`n',path,'UTF-16'
        old := Profiles.Load(path)
        Check(old.steps[1].name='旧 配置' && old.pauseKey!='F8' && old.loops=10,'旧格式导入')
        a := p.steps[2],a.relative := 1,a.baseW := 1920,a.baseH := 1080,a.x := 120,a.y := 90
        Check(Steps.Position(a,3840,2160).x=240,'坐标转换')
        io := TestIO(), en := Engine(io,io,(*)=>0,(*)=>0)
        p.steps[3].enabled := 0
        en.Run(p)
        Check(io.hits=10,'默认循环和禁用步骤')
        io.raw := '敏捷', en.Run(p)
        Check(io.hits=10,'下一轮')
        io.raw := '力量暴击',s.pass := 4,s.passTo := 3
        Steps.Reorder(p.steps,3,2)
        Check(s.passTo=2,'跳转跟随目标')
        s.passTo := 1,p.budget := 3,guard := false
        try en.Run(p)
        catch as e
            guard := InStr(e.Message,'上限')
        Check(guard,'循环跳转保护')
        s.pass := 3
        Check(InStr(en.Run(p),'停止'),'停止分支')
        s.mode := 2,s.timeout := 500,s.interval := 100,s.fail := 3,io.raw := ''
        start := A_TickCount
        Check(InStr(en.Run(p),'停止') && A_TickCount-start>=480,'OCR 超时')
        p.steps := [Steps.New('delay')],p.loops := 1,p.steps[1].delay := 85
        SetTimer ObjBindMethod(en,'Pause'),-30
        SetTimer ObjBindMethod(en,'Pause'),-160
        start := A_TickCount
        en.Run(p)
        Check(A_TickCount-start>=185,'暂停不消耗延迟')
        p.steps[1].delay := 6000
        SetTimer ObjBindMethod(en,'Stop'),-70
        start := A_TickCount
        Check(en.Run(p)='手动停止' && A_TickCount-start<600,'中断延迟')
        TestGui(sample)
        FileAppend 'PASS OCR / conditions / config v1+v2 / loops / branches / pause / stop / GUI`n','*','UTF-8'
    } finally {
        for f in [path,path '.bak',sample]
            if FileExist(f)
                FileDelete f
    }
}
TestGui(sample) {
    app := MacroApp(true)
    try {
        app.ShowMain()
        app.Add('ocr')
        tree := app.editor.tree
        id := tree.tv.GetChild(tree.tv.GetSelection())
        tree.tv.Modify(id,'Select')
        tree.Select(tree.tv,id)
        tree.text.Value := '力量', tree.Sync()
        app.Collect()
        Check(app.p.steps[1].nodes[2].text='力量','自动更新节点')
        app.Add('move'),app.Add('key'),app.Add('delay')
        app.Duplicate(),app.Up(),app.Remove()
        Check(app.p.steps.Length=4 && app.editor.index=4,'队列编辑')
        app.Log('测试')
        Check(InStr(app.logBox.Value,'测试'),'追加日志')
        app.pin.Value := 1,app.UpdatePin()
        Check(WinGetExStyle(app.g.Hwnd)&8,'置顶')
        app.Compact()
        Check(app.compactMode,'精简模式')
        app.Compact()
        app.SetProfile(Profiles.Defaults(),'')
        app.Add('delay')
        app.editor.fields['delay'].Value := 1
        app.loops.Value := 2
        app.Start()
        Check(InStr(app.logBox.Value,'已完成 2 轮'),'GUI 队列 ' app.logBox.Value)
        target := Gui('+AlwaysOnTop -Caption -DPIScale +ToolWindow')
        target.MarginX := 0,target.MarginY := 0
        target.AddPicture('x0 y0 w600 h128',sample)
        target.Show('w600 h128')
        Sleep 220
        target.GetClientPos(&x,&y)
        s := Steps.New('ocr'),s.x := x,s.y := y,s.w := 600,s.h := 128
        for filter in [1,2,3,4] {
            s.filter := filter,s.scale := filter=2 ? 2 : 1
            raw := app.reader.Read(s,()=>false)
            Check(InStr(Conditions.Clean(raw),'力量'),'屏幕截图和预处理 ' filter)
        }
        target.Destroy()
    } finally {
        if FileExist(app.state)
            FileDelete app.state
    }
}
