class DesktopActions {
    Perform(s) {
        p := Steps.Position(s)
        switch s.type {
            case 'move': MouseMove p.x,p.y,0
            case 'click': Click p.x,p.y,s.button=1 ? 'Left' : 'Right'
            case 'key':
                if WinActive('ahk_pid ' DllCall('GetCurrentProcessId'))
                    throw Error('宏窗口正在接收键盘输入，已停止。请先切到目标窗口。')
                if s.literal
                    SendText s.key
                else {
                    key := LTrim(s.key,'!+^#')
                    Send SubStr(s.key,1,StrLen(s.key)-StrLen(key)) '{' key '}'
                }
        }
    }
}
class Engine {
    active := false
    stopped := false
    paused := false
    elapsedPause := 0
    __New(reader,actions,logger,progress) {
        this.reader := reader, this.actions := actions, this.logFn := logger, this.progressFn := progress
    }
    Log(t) => this.logFn.Call(t)
    Now() => (this.paused ? this.pauseAt : DllCall('GetTickCount64','int64'))-this.elapsedPause
    Pause(*) {
        if !this.active || this.stopped
            return
        if this.paused {
            this.elapsedPause += DllCall('GetTickCount64','int64')-this.pauseAt
            this.paused := false
        } else {
            this.pauseAt := DllCall('GetTickCount64','int64')
            this.paused := true
        }
        this.Log(this.paused ? '已暂停' : '继续运行')
    }
    Stop(*) {
        this.stopped := true, this.paused := false
    }
    Ready() {
        Sleep -1
        while this.paused && !this.stopped
            Sleep 15
        return !this.stopped
    }
    Wait(ms) {
        end := this.Now()+ms
        while this.Ready() && this.Now()<end
            Sleep Min(15,Max(1,end-this.Now()))
        return !this.stopped
    }
    Recognize(s) {
        deadline := this.Now()+s.timeout
        loop {
            if !this.Ready()
                return 3
            started := this.Now()
            if started>=deadline
                break
            try raw := this.reader.Read(s,()=> this.stopped || this.Now()>=deadline)
            catch OcrInterrupted {
                if this.stopped
                    return 3
                break
            }
            if !this.Ready()
                return 3
            if this.Now()>=deadline
                break
            outcome := Conditions.Check(s,raw)
            this.Log('识别 ' (this.Now()-started) ' ms  ·  ' (outcome.empty ? '未读到文字' : raw))
            for detail in outcome.details
                this.Log(detail)
            this.Log(outcome.ok ? '组合条件满足' : '组合条件未满足')
            if outcome.ok
                return s.pass=4 ? -s.passTo : s.pass
            if s.mode=1
                return s.fail=4 ? -s.failTo : s.fail
            this.Wait(Min(s.interval,Max(0,deadline-this.Now())))
        }
        this.Log('OCR 等待超时')
        return s.fail=4 ? -s.failTo : s.fail
    }
    Execute(s) {
        if s.type='ocr'
            return this.Recognize(s)
        if s.type='delay' {
            this.Wait(s.delay)
            return 1
        }
        loop s.count {
            if !this.Ready()
                return 3
            this.actions.Perform(s)
            if A_Index<s.count
                this.Wait(s.gap)
        }
        return 1
    }
    Run(p, first:=1, mode:='all', settle:=0) {
        if this.active
            return
        Profiles.Check(p)
        list := p.steps
        if !list.Length || first<1 || first>list.Length
            throw Error('请先选择或添加步骤')
        this.stopped := false, this.paused := false, this.elapsedPause := 0, this.active := true
        rounds := mode='all' ? p.loops : 1
        try {
            this.Wait(settle)
            loop rounds {
                round := A_Index, i := first, used := 0
                while i<=list.Length {
                    if !this.Ready()
                        return '手动停止'
                    s := list[i]
                    if ++used>p.budget
                        throw Error('已达到每轮 ' p.budget ' 步上限，请检查跳转')
                    if !s.enabled && mode!='single' {
                        i++
                        continue
                    }
                    this.progressFn.Call(round,rounds,i,s)
                    result := this.Execute(s)
                    if this.stopped
                        return '手动停止'
                    if mode='single'
                        return '单步完成 · ' (result<0 ? '跳转到 ' (-result) : ['继续下一步','开始下一轮','停止运行'][result])
                    if result=3
                        return '满足停止分支'
                    if result=2
                        break
                    if result<0 {
                        this.Wait(15)
                        i := -result
                    } else
                        i++
                }
                if !this.Wait(15)
                    return '手动停止'
            }
            return '已完成 ' rounds ' 轮'
        } finally
            this.active := false, this.paused := false
    }
}
