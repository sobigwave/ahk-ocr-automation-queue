class StepEditor {
    index := 0
    updating := false
    __New(app) {
        this.app := app, this.fields := Map(), this.items := []
        this.group := 'all'
        this.Label(516,104,'步骤名称')
        this.Field('name',586,100,285)
        this.Field('enabled',884,104,100,'启用步骤')
        this.group := 'position'
        this.Label(516,141,'X'), this.Field('x',536,137,68)
        this.Label(610,141,'Y'), this.Field('y',630,137,68)
        this.pickBtn := this.Button('x704 y135 w80 h28','拾取位置',(*)=>this.Pick())
        this.Field('relative',792,141,196,'按主屏宽高比例换算')
        this.group := 'ocr'
        this.Label(516,177,'宽'), this.Field('w',536,173,68)
        this.Label(610,177,'高'), this.Field('h',630,173,68)
        this.Button('x704 y171 w80 h28','预览原图',(*)=>this.Preview())
        this.Field('scale',792,173,64,['1×','2×','3×','4×'])
        this.Field('filter',863,173,125,['原图','灰度','反色','二值化'])
        this.Field('mode',516,207,114,['判断一次','等待满足'])
        this.Label(638,211,'间隔'), this.Field('interval',675,207,62)
        this.Label(744,211,'超时'), this.Field('timeout',782,207,75)
        this.Label(864,211,'阈值'), this.Field('threshold',903,207,85)
        this.Field('normalize',516,244,180,'忽略空格和换行')
        this.Label(692,244,'时间单位为毫秒   ·   阈值 1–255')
        this.tree := ConditionEditor(this)
        actions := ['继续下一步','开始下一轮','停止运行','跳转到步骤']
        this.Label(516,478,'满足')
        this.Field('pass',556,474,123,actions),this.Field('passTo',684,474,45)
        this.Label(736,478,'未满足')
        this.Field('fail',791,474,140,actions),this.Field('failTo',938,474,50)
        this.group := 'delay'
        this.Label(516,153,'等待毫秒数'),this.Field('delay',617,149,115)
        this.group := 'click'
        this.Label(516,184,'鼠标按键'), this.Field('button',607,180,120,['左键','右键'])
        this.group := 'key'
        this.Label(516,146,'按键或文字'),this.Field('key',616,142,366)
        this.Field('literal',516,183,135,'原样发送文字')
        this.Label(657,183,'组合键示例  ^c、!a、+b、#d')
        this.group := 'repeat'
        this.Label(516,228,'重复次数'),this.Field('count',605,224,85)
        this.Label(706,228,'间隔（毫秒）'),this.Field('gap',818,224,100)
        this.group := 'empty'
        this.Add('Text','x518 y220 w463 Center c94ACC5','选择左侧步骤，或添加一个新步骤开始编辑')
        this.Show(0)
    }
    Add(kind,opts,init?) {
        c := this.app.g.Add(kind,opts ' Hidden',init?)
        this.items.Push([this.group,c])
        return c
    }
    Label(x,y,str) => this.Add('Text',Format('x{} y{} cB7CBE3',x,y),str)
    Button(opts,str,fn) {
        b := this.Add('Button',opts,str)
        b.OnEvent('Click',fn)
        return b
    }
    Field(k,x,y,w,options?) {
        pos := Format('x{} y{} w{}',x,y,w)
        if !IsSet(options)
            c := this.Add('Edit',pos ' Background24344B cFFFFFF')
        else if options is Array
            c := this.Add('DropDownList',pos,options)
        else
            c := this.Add('Checkbox',pos ' cD5E4F6',options)
        this.fields[k] := c
        c.OnEvent(c.Type='CheckBox' ? 'Click' : 'Change',ObjBindMethod(this,'Changed',k))
    }
    Changed(k,*) {
        if this.updating || !this.index || this.app.busy
            return
        this.app.Mark()
        if k='relative' && this.fields[k].Value
            this.draft.baseW := A_ScreenWidth,this.draft.baseH := A_ScreenHeight
        if k='pass' || k='fail'
            this.fields[k 'To'].Enabled := this.fields[k].Value=4
        if k='filter'
            this.fields['threshold'].Enabled := this.fields[k].Value=4
        this.Commit(false)
    }
    Show(i) {
        this.updating := true, this.index := i, this.tree.current := 0
        typ := i ? this.app.p.steps[i].type : 'empty'
        if i {
            this.draft := Steps.Copy(this.app.p.steps[i])
            for k,c in this.fields
                c.Value := this.draft.%k%
        }
        for pair in this.items {
            group := pair[1],c := pair[2]
            c.Visible := group=typ || (i && group='all') || (group='position' && (typ='ocr' || typ='click' || typ='move')) || (group='repeat' && (typ='click' || typ='key'))
        }
        this.pickBtn.Text := typ='ocr' ? '框选区域' : '拾取位置'
        if typ='ocr' {
            this.tree.Draw()
            this.fields['passTo'].Enabled := this.draft.pass=4
            this.fields['failTo'].Enabled := this.draft.fail=4
            this.fields['threshold'].Enabled := this.draft.filter=4
        }
        this.updating := false
    }
    Commit(strict:=true) {
        if !this.index || this.updating
            return
        s := this.draft
        for k,c in this.fields {
            if !c.Visible
                continue
            if k='key' || k='name'
                s.%k% := c.Value
            else if RegExMatch(c.Value '','^-?\d+$')
                s.%k% := Integer(c.Value)
            else if strict && c.Enabled
                throw Error('请填写整数参数  ' k)
        }
        if strict
            Steps.Validate(s,this.app.p.steps.Length)
        this.app.p.steps[this.index] := s
        this.app.Row(this.index)
    }
    Enable(on) {
        for pair in this.items
            pair[2].Enabled := on
    }
    Pick() {
        a := this.app
        a.busy := true,a.g.Hide()
        try {
            result := RegionPicker.Pick(this.draft.type='ocr')
            if result {
                for k,v in result.OwnProps()
                    this.fields[k].Value := v
                this.draft.baseW := A_ScreenWidth,this.draft.baseH := A_ScreenHeight
            }
        } catch as err
            a.Log(err.Message)
        finally {
            a.busy := false,a.g.Show()
            if IsSet(result) && result
                a.Mark()
            this.Commit(false)
        }
    }
    Preview() {
        a := this.app
        try {
            this.Commit()
            a.busy := true,a.g.Hide()
            Sleep 200
            RegionPicker.Preview(this.draft)
        } catch as err
            a.Log(err.Message)
        finally
            a.busy := false,a.g.Show()
    }
}
