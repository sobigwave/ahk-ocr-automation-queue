class Journal {
    static Append(box,line,follow:=true) {
        length := DllCall('GetWindowTextLengthW','ptr',box.Hwnd)
        top := SendMessage(0xCE,0,0,box)
        if length>42000 {
            box.Value := SubStr(box.Value,-26000)
            length := DllCall('GetWindowTextLengthW','ptr',box.Hwnd)
        }
        SendMessage 0xB1,length,length,box
        SendMessage 0xC2,0,StrPtr(SubStr(line,1,12000) '`r`n'),box
        if follow
            SendMessage 0x115,7,0,box
        else
            SendMessage 0xB6,0,top-SendMessage(0xCE,0,0,box),box
    }
}
