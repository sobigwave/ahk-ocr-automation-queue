class RegionPicker {
    static Pick(rect) {
        shade := Gui('+AlwaysOnTop -Caption +ToolWindow -DPIScale')
        shade.BackColor := '111827'
        border := Gui('+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x20')
        border.BackColor := '34D399'
        try {
            KeyWait 'LButton'
            WinSetTransparent 28,shade.Hwnd
            shade.Show(Format('x{} y{} w{} h{}',SysGet(76),SysGet(77),SysGet(78),SysGet(79)))
            ToolTip rect ? '拖动框选区域  ·  Esc 取消' : '单击拾取坐标  ·  Esc 取消'
            while !GetKeyState('LButton','P') {
                if GetKeyState('Esc','P')
                    return 0
                Sleep 10
            }
            MouseGetPos &x1,&y1
            if !rect {
                KeyWait 'LButton'
                return {x:x1,y:y1}
            }
            loop {
                MouseGetPos &x2,&y2
                x := Min(x1,x2), y := Min(y1,y2), w := Max(1,Abs(x2-x1)), h := Max(1,Abs(y2-y1))
                if GetKeyState('Esc','P') {
                    KeyWait 'LButton'
                    return 0
                }
                if !GetKeyState('LButton','P')
                    return {x:x,y:y,w:w,h:h}
                if w>4 && h>4 {
                    region := Format('0-0 {1}-0 {1}-{2} 0-{2} 0-0 2-2 2-{4} {3}-{4} {3}-2 2-2 0-0',w,h,w-2,h-2)
                    WinSetRegion region,border.Hwnd
                    border.Show(Format('NA x{} y{} w{} h{}',x,y,w,h))
                }
                ToolTip Format('{}, {}   ·   {} × {}',x,y,w,h)
                Sleep 15
            }
        } finally {
            ToolTip()
            border.Destroy(), shade.Destroy()
            KeyWait 'Escape'
        }
    }
    static Preview(s) {
        p := Steps.Position(s)
        if Max(p.w,p.h)>OCR.MaxImageDimension
            throw Error('预览区域太大')
        bmp := OCR.CreateHBitmap(p.x,p.y,p.w,p.h)
        preview := Gui('+AlwaysOnTop +ToolWindow','原图预览  ·  ' p.w ' × ' p.h)
        ratio := Min(1, A_ScreenWidth*0.65/p.w,A_ScreenHeight*0.65/p.h)
        preview.AddPicture('w' Max(1,Round(p.w*ratio)) ' h' Max(1,Round(p.h*ratio)),'HBITMAP:*' bmp.ptr)
        preview.OnEvent('Escape', (g,*)=>g.Destroy())
        preview.OnEvent('Close', (g,*)=>g.Destroy())
        hwnd := preview.Hwnd
        preview.Show()
        WinWaitClose hwnd
    }
}
