class Overlay {
    __New(app) {
        this.app := app
        g := this.g := Gui('+AlwaysOnTop -MaximizeBox +ToolWindow','天使坩埚  ·  运行监视')
        g.BackColor := '111827', g.SetFont('s10 cE6EEF8','Microsoft YaHei UI')
        this.status := g.AddText('xm w310 h42 c66E4BE','就绪')
        this.logBox := g.AddEdit('xm w310 r6 ReadOnly Background1C293C')
        app.Btn(g,'xm w94','暂停 / 继续','Pause')
        app.Btn(g,'x+6 w90','停止','Stop')
        app.Btn(g,'x+6 w110','展开主窗口','Compact')
        g.AddText('xm y+12','透明度')
        this.opacity := g.AddSlider('x+12 yp-3 w220 Range110-255',Max(110,Min(255,IniRead(app.state,'View','Alpha',245))))
        this.opacity.OnEvent('Change',(*)=>WinSetTransparent(this.opacity.Value,g))
        g.OnEvent('Close',ObjBindMethod(app,'Compact'))
    }
    Show() {
        x := IniRead(this.app.state,'View','X',20), y := IniRead(this.app.state,'View','Y',50)
        if !IsInteger(x) || !IsInteger(y) || x<SysGet(76) || y<SysGet(77) || x>SysGet(76)+SysGet(78)-90 || y>SysGet(77)+SysGet(79)-35
            x := 20,y := 50
        this.g.Show('NA x' x ' y' y)
        WinSetTransparent this.opacity.Value,this.g
    }
    Hide() {
        this.g.GetPos(&x,&y)
        try {
            IniWrite x,this.app.state,'View','X'
            IniWrite y,this.app.state,'View','Y'
            IniWrite this.opacity.Value,this.app.state,'View','Alpha'
        }
        this.g.Hide()
    }
}
