class Steps {
    static names := Map('ocr','文字识别','click','鼠标点击','move','移动鼠标','delay','延迟','key','键盘')
    static New(kind) {
        return {type:kind, name:this.names[kind], enabled:1, x:0,y:0,w:400,h:200,
            relative:0,baseW:A_ScreenWidth,baseH:A_ScreenHeight, button:1,count:1,gap:50,
            delay:300, key:'Space',literal:0, mode:1,interval:500,timeout:10000,pass:1,fail:2,
            passTo:1,failTo:1,normalize:1,scale:1,filter:1,threshold:128,
            nodes:[{parent:0,kind:1,text:'',active:1},{parent:1,kind:3,text:'文字1',active:1}]}
    }
    static Copy(s) {
        t := s.Clone(), t.nodes := []
        for n in s.nodes
            t.nodes.Push(n.Clone())
        return t
    }
    static Position(s, width?, height?) {
        rx := s.relative ? (width ?? A_ScreenWidth)/s.baseW : 1
        ry := s.relative ? (height ?? A_ScreenHeight)/s.baseH : 1
        return {x:Round(s.x*rx), y:Round(s.y*ry), w:Max(1,Round(s.w*rx)), h:Max(1,Round(s.h*ry))}
    }
    static Range(v,lo,hi,label) {
        if !IsInteger(v) || v < lo || v > hi
            throw Error(label ' 应为 ' lo ' 至 ' hi ' 的整数')
    }
    static Validate(s, total) {
        if !this.names.Has(s.type) || !Trim(s.name)
            throw Error('请检查步骤类型和名称')
        for k in ['enabled','relative','normalize','literal']
            this.Range(s.%k%,0,1,k)
        this.Range(s.baseW,1,100000,'参考宽度'), this.Range(s.baseH,1,100000,'参考高度')
        this.Range(s.x,-100000,100000,'X'), this.Range(s.y,-100000,100000,'Y')
        this.Range(s.count,1,100,'次数'), this.Range(s.gap,0,86400000,'间隔')
        this.Range(s.button,1,2,'按键'), this.Range(s.delay,0,86400000,'延迟')
        if s.type = 'key' {
            if !StrLen(s.key) || (!s.literal && (!RegExMatch(s.key,'i)^[!+^#]*[a-z0-9]+$') || !GetKeyVK(LTrim(s.key,'!+^#'))))
                throw Error('输入单个按键名或组合键，如 Space、F1、^c。发送文字请勾选原样文本。')
        }
        if s.type != 'ocr'
            return
        this.Range(s.w,1,10000,'宽'), this.Range(s.h,1,10000,'高')
        this.Range(s.interval,100,86400000,'重试间隔'), this.Range(s.timeout,500,86400000,'超时')
        this.Range(s.mode,1,2,'模式'), this.Range(s.scale,1,4,'放大倍数')
        this.Range(s.filter,1,4,'图像处理'), this.Range(s.threshold,1,255,'二值化阈值')
        for k in ['pass','fail'] {
            this.Range(s.%k%,1,4,'分支')
            dest := k 'To'
            if s.%k% = 4
                this.Range(s.%dest%,1,total,'跳转目标')
        }
        Conditions.Validate(s.nodes)
    }
    ; Reorder by object identity so existing jumps keep their logical destination.
    static Reorder(queue, from, dest) {
        prior := queue.Clone()
        if !dest {
            for s in queue
                if s != queue[from] && s.type = 'ocr' && ((s.pass=4 && s.passTo=from) || (s.fail=4 && s.failTo=from))
                    throw Error('有 OCR 步骤跳转到此处，请先修改跳转目标。')
            queue.RemoveAt(from)
        } else
            queue.InsertAt(dest,queue.RemoveAt(from))
        ids := Map()
        for i,s in queue
            ids[s] := i
        for s in queue {
            if s.type != 'ocr'
                continue
            if s.pass=4
                s.passTo := ids[prior[s.passTo]]
            if s.fail=4
                s.failTo := ids[prior[s.failTo]]
        }
    }
}
