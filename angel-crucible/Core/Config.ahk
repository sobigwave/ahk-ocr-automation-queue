class Profiles {
    static Defaults() => {loops:10,startKey:'F6',stopKey:'F7',pauseKey:'F8',alwaysOnTop:0, budget:1000,steps:[]}
    static Check(p) {
        Steps.Range(p.loops,1,1000000,'最大循环次数')
        Steps.Range(p.budget,1,100000,'每轮步数上限')
        Steps.Range(p.alwaysOnTop,0,1,'置顶开关')
        Steps.Range(p.steps.Length,0,1000,'步骤数')
        seen := Map()
        for k in [p.startKey,p.stopKey,p.pauseKey] {
            name := LTrim(k,'^!+')
            code := GetKeyVK(name)
            if !code || !RegExMatch(k,'i)^[!+^]*[a-z0-9]+$')
                throw Error('请设置有效快捷键')
            sig := Format('{}:{}{}{}',code,!!InStr(k,'^'),!!InStr(k,'!'),!!InStr(k,'+'))
            if seen.Has(sig)
                throw Error('开始、停止、暂停快捷键不能相同')
            seen[sig] := 1
        }
        for i,s in p.steps {
            try Steps.Validate(s,p.steps.Length)
            catch as err
                throw Error('第 ' i ' 步 · ' err.Message)
        }
    }
    static Encode(t) {
        t := StrReplace(t,'%','%25')
        for k,v in Map(' ','%20','`r','%0D','`n','%0A','`t','%09','"','%22',"'",'%27')
            t := StrReplace(t,k,v)
        return t
    }
    static Decode(t,v2) {
        if v2
            t := StrReplace(StrReplace(StrReplace(t,'%22','"'),'%27',"'"),'%09','`t')
        return StrReplace(StrReplace(StrReplace(StrReplace(t,'%20',' '),'%0A','`n'),'%0D','`r'),'%25','%')
    }
    static Load(path) {
        version := Integer(IniRead(path,'App','Version'))
        Steps.Range(version,1,2,'配置版本')
        p := this.Defaults()
        for k,v in p.OwnProps() {
            if k!='steps' {
                raw := IniRead(path,'App',k,v)
                p.%k% := IsInteger(v) ? Integer(raw) : raw
            }
        }
        if version=1 && (p.startKey='F8' || p.stopKey='F8')
            p.pauseKey := (p.startKey='F11' || p.stopKey='F11') ? 'F12' : 'F11'
        count := Integer(IniRead(path,'App','Steps'))
        Steps.Range(count,0,1000,'步骤数')
        loop count {
            sec := 'Step' A_Index
            s := Steps.New(IniRead(path,sec,'type'))
            for k,v in s.OwnProps() {
                if k='nodes'
                    continue
                val := this.Decode(IniRead(path,sec,k,v),version=2)
                s.%k% := IsInteger(v) ? Integer(val) : val
            }
            s.nodes := []
            if s.type='ocr' {
                num := Integer(IniRead(path,sec,'Nodes'))
                Steps.Range(num,1,2000,'节点数')
                loop num {
                    ns := sec '-Node' A_Index
                    s.nodes.Push({parent:Integer(IniRead(path,ns,'parent')),kind:Integer(IniRead(path,ns,'kind')),
                        text:this.Decode(IniRead(path,ns,'text',''),version=2),active:Integer(IniRead(path,ns,'active',1))})
                }
            }
            p.steps.Push(s)
        }
        this.Check(p)
        return p
    }
    static Save(p,path) {
        this.Check(p)
        tmp := path '.' DllCall('GetCurrentProcessId') '.tmp'
        data := '[App]`r`nVersion=2`r`nSteps=' p.steps.Length '`r`n'
        for k,v in p.OwnProps()
            if k!='steps'
                data .= k '=' v '`r`n'
        for i,s in p.steps {
            sec := 'Step' i
            data .= '[' sec ']`r`n'
            for k,v in s.OwnProps()
                if k!='nodes'
                    data .= k '=' this.Encode(v) '`r`n'
            if s.type!='ocr'
                continue
            data .= 'Nodes=' s.nodes.Length '`r`n'
            for j,n in s.nodes {
                data .= '[' sec '-Node' j ']`r`n'
                for k,v in n.OwnProps()
                    data .= k '=' this.Encode(v) '`r`n'
            }
        }
        try {
            f := FileOpen(tmp,'w','UTF-16')
            f.Write(data), f.Close()
            this.Load(tmp)
            if FileExist(path)
                FileCopy path,path '.bak',1
            FileMove tmp,path,1
        } finally {
            if FileExist(tmp)
                try FileDelete tmp
        }
    }
}
