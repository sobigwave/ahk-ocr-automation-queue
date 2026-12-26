class MacroApp {
    busy := false
    dirty := false
    compactMode := false
    selecting := false
    path := ''
    keys := []
    drag := 0
    __New(test:=false) {
        this.test := test
        this.state := test ? A_Temp '\angel-test-' DllCall('GetCurrentProcessId') '.ini' : A_ScriptDir '\view.ini'
        this.p := Profiles.Defaults()
        this.reader := OcrService()
        this.engine := Engine(this.reader,DesktopActions(),ObjBindMethod(this,'Log'),ObjBindMethod(this,'Progress'))
        g := this.g := Gui('-MaximizeBox','天使坩埚宏   /   2.0')
        MonitorGetWorkArea MonitorGetPrimary(),&left,&top,&right,&bottom
        avail := bottom-top
        if avail<800*A_ScreenDPI/96 || right-left<1024*A_ScreenDPI/96 {
            g.Opt('-DPIScale')
            this.height := Max(681,Min(754,avail-42))
        } else
            this.height := 754
        this.fontSize := (avail<800*A_ScreenDPI/96 || right-left<1024*A_ScreenDPI/96) ? Max(6,Round(960/A_ScreenDPI)) : 10
        g.BackColor := '101A2B',g.SetFont('s' this.fontSize ' cE5EFFB','Microsoft YaHei UI')
        try DllCall('dwmapi\DwmSetWindowAttribute','ptr',g.Hwnd,'uint',20,'int*',1,'uint',4)
        g.OnEvent('Close',ObjBindMethod(this,'Close'))
        this.locks := []
        g.SetFont('s' (this.fontSize+4) ' bold c67E8C1')
        g.AddText('x18 y12 w224','天使坩埚  /  2.0')
        g.SetFont('s' this.fontSize ' norm cDAE7F7')
        this.profiles := g.AddDropDownList('x244 y14 w184')
        this.profiles.OnEvent('Change',ObjBindMethod(this,'SwitchFile'))
        this.locks.Push(this.profiles)
        this.Tool('x436 y12 w60 h28','新建','NewFile')
        this.Tool('x502 y12 w66 h28','导入','Open')
        this.Tool('x574 y12 w66 h28','保存','Save')
        this.Tool('x646 y12 w78 h28','另存为','SaveAs')
        this.pin := g.AddCheckbox('x748 y17 w110','窗口置顶')
        this.pin.OnEvent('Click',ObjBindMethod(this,'UpdatePin'))
        this.Btn(g,'x870 y12 w118 h28','精简模式','Compact')
        g.AddText('x18 y64 w135 c67E8C1','01   执行队列')
        g.AddText('x156 y64 w330 c9CB3CF','拖动排序   ·   双击切换启用状态')
        g.AddText('x516 y64 w140 c67E8C1','02   步骤参数')
        this.caption := g.AddText('x660 y64 w328 Right cA2B7D2','')
        this.lv := g.AddListView('x18 y98 w476 h282 -Multi NoSort -ReadOnly Background18253A cE6F0FD',['#','类型','名称','摘要'])
        this.lv.Opt('+ReadOnly')
        for i,w in [43,78,146,187]
            this.lv.ModifyCol(i,w)
        this.lv.OnEvent('ItemSelect',ObjBindMethod(this,'Selected'))
        this.lv.OnEvent('DoubleClick',ObjBindMethod(this,'Toggle'))
        this.lv.OnNotify(-109,ObjBindMethod(this,'DragStart'))
        this.locks.Push(this.lv)
        for i,kind in ['ocr','click','move','delay','key']
            this.Tool('x' (18+(i-1)*96) ' y389 h30 w91','＋ ' . ['OCR','点击','移动','延迟','键盘'][i],'Add',kind)
        for i,action in ['Up','Down','Duplicate','Remove','UndoEdit']
            this.Tool('x' (18+(i-1)*96) ' y427 h28 w91',['上移','下移','复制','删除','撤销编辑'][i],action)
        for i,action in ['Single','FromHere','Probe']
            this.Tool('x' (18+(i-1)*160) ' y465 h30 w154',['单步测试','从此执行一轮','检查中文 OCR'][i],action)
        this.editor := StepEditor(this)
        for i,field in ['loops','budget','startKey','stopKey','pauseKey'] {
            x := [18,154,319,467,615][i]
            g.AddText('x' x ' y524',['循环','每轮步数','开始','停止','暂停'][i])
            c := g.Add(i<=2 ? 'Edit' : 'Hotkey','x' (x+(i=2 ? 73 : 44)) ' y519 w82' (i<=2 ? ' Number Background24344B cFFFFFF' : ''))
            this.%field% := c, this.locks.Push(c)
            c.OnEvent('Change',ObjBindMethod(this,'Mark'))
        }
        this.Tool('x762 y518 w93 h28','应用热键','Apply')
        this.Tool('x863 y518 w125 h28','开始运行','Start')
        this.status := g.AddText('x18 y563 w680 h22 c67E8C1','就绪')
        this.bar := g.AddProgress('x18 y589 w694 h5 Background25344A c48DBB6 -Smooth',0)
        this.Btn(g,'x725 y560 w125 h34','暂停 / 继续','Pause')
        this.Btn(g,'x862 y560 w126 h34','停止','Stop')
        g.AddText('x18 y613 w200 c67E8C1','03   运行日志')
        this.follow := g.AddCheckBox('x688 y612 w105 Checked','自动滚动')
        this.Btn(g,'x800 y606 w88 h27','复制日志','CopyLog')
        this.Btn(g,'x899 y606 w89 h27','清空','Clear')
        this.logBox := g.AddEdit('x18 y640 w970 h' (this.height-654) ' ReadOnly Background18253A cD5E8FC')
        this.overlay := Overlay(this)
        this.SetProfile(this.p,'')
        if !test {
            last := IniRead(this.state,'View','Last','')
            if !FileExist(last)
                last := A_ScriptDir '\默认配置.ini'
            if FileExist(last)
                this.Load(last)
            this.ShowMain()
            this.Log('就绪  ·  ' this.p.startKey ' 开始   ' this.p.stopKey ' 停止   ' this.p.pauseKey ' 暂停或继续')
        }
    }
    ShowMain() {
        this.g.Show('w1006 h' this.height)
    }
    Btn(g,options,label,method,args*) {
        b := g.AddButton(options,label)
        b.OnEvent('Click',ObjBindMethod(this,method,args*))
        return b
    }
    Tool(options,label,method,args*) => this.locks.Push(this.Btn(this.g,options,label,method,args*))
    Log(t) {
        stamp := FormatTime(,'HH:mm:ss')
        if t='已暂停' || t='继续运行'
            this.status.Text := this.overlay.status.Text := t
        Journal.Append(this.logBox,stamp '   ' t,this.follow.Value)
        Journal.Append(this.overlay.logBox,t)
    }
    CopyLog(*) => A_Clipboard := this.logBox.Value
    Clear(*) => (this.logBox.Value:='',this.overlay.logBox.Value:='')
    Progress(r,total,i,s) {
        this.bar.Value := Round(100*((r-1)+(i-1)/this.p.steps.Length)/total)
        this.status.Text := this.overlay.status.Text := Format('第 {} / {} 轮    ·    步骤 {}    {}',r,total,i,s.name)
        this.Log(this.status.Text)
    }
    Mark(*) {
        if this.busy || this.selecting
            return
        this.dirty := true
        this.caption.Text := '已修改   ·   保存后写入配置'
    }
    UpdatePin(*) {
        this.g.Opt(this.pin.Value ? '+AlwaysOnTop' : '-AlwaysOnTop')
        this.Mark()
    }
    Compact(*) {
        if this.compactMode {
            this.overlay.Hide(),this.ShowMain()
        } else {
            try this.editor.Commit()
            catch as err {
                this.Log(err.Message)
                return true
            }
            this.g.Hide(),this.overlay.Show()
        }
        this.compactMode := !this.compactMode
        return true
    }
    BindKeys(p) {
        if this.test
            return
        next := [p.startKey,p.stopKey,p.pauseKey]
        actions := ['Start','Stop','Pause']
        old := this.keys
        try {
            for k in old
                Hotkey k,'Off'
            for i,k in next
                Hotkey k,ObjBindMethod(this,actions[i]),'On'
            this.keys := next
        } catch as err {
            for k in next
                try Hotkey k,'Off'
            for i,k in old
                Hotkey k,ObjBindMethod(this,actions[i]),'On'
            throw err
        }
    }
    Collect() {
        this.editor.Commit()
        p := this.p.Clone()
        for k in ['loops','budget','startKey','stopKey','pauseKey']
            p.%k% := (k='loops'||k='budget') ? Integer(this.%k%.Value) : this.%k%.Value
        p.alwaysOnTop := this.pin.Value
        Profiles.Check(p)
        this.BindKeys(p)
        this.p := p
    }
    Apply(*) {
        try {
            this.Collect()
            this.Log('快捷键已应用')
        } catch as err
            this.Log('无法应用 · ' err.Message)
    }
    SetProfile(p,path) {
        Profiles.Check(p)
        this.BindKeys(p)
        this.selecting := true
        this.p := p,this.path := path
        for k in ['loops','budget','startKey','stopKey','pauseKey']
            this.%k%.Value := p.%k%
        this.pin.Value := p.alwaysOnTop,this.UpdatePin()
        this.Refresh(p.steps.Length ? 1 : 0)
        this.dirty := false,this.caption.Text := path ? '已载入' : '新配置'
        this.Files()
    }
    Files() {
        this.paths := [],labels := [], idx := 1
        SplitPath this.path,&file,&dir
        if !dir
            dir := A_ScriptDir
        this.paths.Push(this.path),labels.Push(file ? file : '新配置')
        loop files dir '\*.ini','F' {
            if A_LoopFileFullPath!=this.path && A_LoopFileFullPath!=this.state && IniRead(A_LoopFileFullPath,'App','Version','')!='' {
                this.paths.Push(A_LoopFileFullPath),labels.Push(A_LoopFileName)
            }
        }
        this.profiles.Delete(),this.profiles.Add(labels),this.profiles.Choose(idx)
        if this.path && !this.test
            try IniWrite this.path,this.state,'View','Last'
    }
    Confirm() {
        if !this.dirty
            return true
        answer := MsgBox('保存当前配置的修改吗？','有未保存的修改','YesNoCancel Owner' this.g.Hwnd)
        return answer='Yes' ? this.Save() : answer='No'
    }
    SwitchFile(*) {
        path := this.paths[this.profiles.Value]
        if path!=this.path && this.Confirm()
            this.Load(path)
        this.profiles.Choose(1)
    }
    NewFile(*) {
        if this.Confirm()
            this.SetProfile(Profiles.Defaults(),'')
    }
    Open(*) {
        if this.Confirm() && (path:=FileSelect(1,A_ScriptDir,'导入配置','队列 (*.ini)'))
            this.Load(path)
    }
    Load(path) {
        try {
            this.SetProfile(Profiles.Load(path),path)
            this.Log('已加载 ' path)
        } catch as err
            this.Log('加载失败 · ' err.Message)
    }
    SaveAs(*) => this.Write(true)
    Save(*) => this.Write(false)
    Write(choose) {
        try {
            this.Collect()
            path := this.path
            if choose || !path {
                path := FileSelect('S16',A_ScriptDir '\默认配置.ini','保存配置','配置 (*.ini)')
                if !path
                    return false
                if !RegExMatch(path,'i)\.ini$')
                    path .= '.ini'
            }
            if path=this.state
                throw Error('view.ini 用于保存窗口状态，请换个文件名')
            Profiles.Save(this.p,path)
            this.path := path,this.Files(),this.dirty := false,this.caption.Text := '已保存'
            this.Log('已保存 ' path)
            return true
        } catch as err
            this.Log('保存失败 · ' err.Message)
        return false
    }
    Row(i) {
        s := this.p.steps[i]
        switch s.type {
            case 'ocr': desc := s.w '×' s.h '  ·  ' s.scale '×  ' (s.mode=1 ? '单次' : '等待')
            case 'click','move': desc := (s.type='move' ? '' : s.button=1 ? '左键 ' : '右键 ') s.x ', ' s.y
            case 'delay': desc := s.delay ' ms'
            case 'key': desc := s.key
        }
        this.lv.Modify(i,'',i,s.enabled ? Steps.names[s.type] : '已禁用',s.name,desc)
    }
    Refresh(i) {
        this.selecting := true
        this.lv.Delete()
        for j,s in this.p.steps {
            this.lv.Add('','')
            this.Row(j)
        }
        if i
            this.lv.Modify(i,'Select Focus Vis')
        this.Edit(i)
        this.selecting := false
    }
    Edit(i) {
        this.original := i ? Steps.Copy(this.p.steps[i]) : 0
        this.editor.Show(i)
    }
    Selected(ctrl,i,selected) {
        if !selected || this.selecting || this.busy || i=this.editor.index || i!=ctrl.GetNext()
            return
        try {
            this.editor.Commit()
            this.Edit(i)
        } catch as err {
            this.Log(err.Message)
            ctrl.Modify(this.editor.index,'Select Focus')
        }
    }
    Toggle(ctrl,i) {
        if i && !this.busy && i=this.editor.index {
            c := this.editor.fields['enabled']
            c.Value := !c.Value
            this.editor.Changed('enabled')
        }
    }
    Up(*) => this.Change('move',this.editor.index-1)
    Down(*) => this.Change('move',this.editor.index+1)
    Duplicate(*) => this.Change('copy')
    Remove(*) => this.Change('remove')
    UndoEdit(*) => this.Change('undo')
    Add(kind,*) => this.Change('add',kind)
    Change(op,arg:=0) {
        if this.busy
            return
        i := this.editor.index, list := this.p.steps
        if !i && op!='add'
            return
        try {
            if op!='remove' && op!='undo'
                this.editor.Commit()
            switch op {
                case 'add':
                    list.Push(Steps.New(arg)), i := list.Length
                case 'move':
                    if arg<1 || arg>list.Length || i=arg
                        return
                    Steps.Reorder(list,i,arg),i := arg
                case 'copy':
                    list.Push(Steps.Copy(list[i]))
                    Steps.Reorder(list,list.Length,i+1),i++
                case 'remove':
                    Steps.Reorder(list,i,0),i := Min(i,list.Length)
                case 'undo':
                    list[i] := this.original
            }
            this.Refresh(i),this.Mark()
        } catch as err
            this.Log(err.Message)
    }
    DragStart(ctrl,info) {
        this.drag := NumGet(info,3*A_PtrSize,'int')+1
        SetTimer ObjBindMethod(this,'Drop'),-10
    }
    Drop() {
        KeyWait 'LButton'
        MouseGetPos &x,&y
        pt := Buffer(24,0)
        NumPut('int',x,'int',y,pt)
        DllCall('ScreenToClient','ptr',this.lv.Hwnd,'ptr',pt)
        dest := SendMessage(0x1012,0,pt.Ptr,this.lv)+1
        if this.drag=this.editor.index && dest>=1 && dest<=this.p.steps.Length
            this.Change('move',dest)
    }
    Probe(*) {
        try this.Log('中文 OCR 可用 · ' this.reader.Language())
        catch as err
            this.Log(err.Message)
    }
    Start(*) => this.Run('all')
    FromHere(*) => this.Run('from')
    Single(*) => this.Run('single')
    Pause(*) => this.engine.Pause()
    Stop(*) => this.engine.Stop()
    HasKeyboard(first,mode) {
        for i,s in this.p.steps
            if s.type='key' && (mode='single' ? i=first : s.enabled)
                return true
        return false
    }
    Run(mode) {
        if this.busy || (!this.test && !DllCall('IsWindowEnabled','ptr',this.g.Hwnd))
            return
        try {
            this.Collect()
            first := mode='all' ? 1 : this.editor.index
            if !first
                throw Error('请先选择步骤')
            if !this.p.steps.Length
                throw Error('请先添加步骤')
            if mode!='all' && (mode='from' || this.p.steps[first].type='key' || this.p.steps[first].type='click') {
                if MsgBox('会实际执行所选操作，继续吗？','测试','YesNo Owner' this.g.Hwnd)!='Yes'
                    return
            }
            this.busy := true
            for c in this.locks
                c.Enabled := false
            this.editor.Enable(false)
            if !this.pin.Value && !this.compactMode
                this.g.Minimize()
            else if (WinActive(this.g) || WinActive(this.overlay.g)) && this.HasKeyboard(first,mode)
                throw Error('请切到目标窗口，按 ' this.p.startKey ' 开始。测试键盘时请关闭置顶。')
            this.bar.Value := 0
            result := this.engine.Run(this.p,first,mode,320)
            if InStr(result,'已完成')
                this.bar.Value := 100
            this.Log(result)
            this.status.Text := this.overlay.status.Text := result
        } catch as err {
            this.status.Text := this.overlay.status.Text := '已停止 · ' err.Message
            this.Log(this.status.Text)
        } finally {
            if this.busy {
                for c in this.locks
                    c.Enabled := true
                this.editor.Enable(true)
                this.editor.Show(this.editor.index)
                this.busy := false
                if !this.compactMode
                    this.g.Show('NA')
            }
        }
    }
    Close(*) {
        if this.busy {
            this.Stop()
            return true
        }
        if this.Confirm()
            ExitApp
        return true
    }
}
