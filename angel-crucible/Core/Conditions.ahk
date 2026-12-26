class Conditions {
    static Clean(t) => RegExReplace(t,'[\s\x{3000}\x{A0}]','')
    static Validate(nodes) {
        Steps.Range(nodes.Length,1,2000,'条件数')
        children := Map(), depth := Map(0,0)
        for i,n in nodes {
            Steps.Range(n.active,0,1,'条件状态')
            if !n.active
                continue
            Steps.Range(n.kind,1,4,'条件类型')
            if i=1 ? n.parent != 0 || n.kind>2 : n.parent<1 || n.parent>=i || !children.Has(n.parent)
                throw Error('无效的条件分组')
            depth[i] := depth[n.parent]+1
            if depth[i]>64
                throw Error('嵌套过深，请减少分组层数')
            if i>1
                children[n.parent]++
            if n.kind<=2
                children[i] := 0
            else if !StrLen(this.Clean(n.text))
                throw Error('条件文字不能为空')
        }
        if !children.Has(1)
            throw Error('缺少根分组')
        for id,num in children
            if !num
                throw Error('每个分组都需要至少一个条件')
    }
    static Check(s, raw) {
        clean := this.Clean(raw), empty := !StrLen(clean)
        hay := s.normalize ? clean : raw, flags := Map(), info := []
        for i,n in s.nodes {
            if !n.active
                continue
            if n.kind<=2 {
                flags[i] := n.kind=1
                continue
            }
            needle := s.normalize ? this.Clean(n.text) : n.text
            flags[i] := !empty && (!!InStr(hay,needle,true) = (n.kind=3))
            info.Push((flags[i] ? '✓ ' : '× ') (n.kind=3 ? '包含 ' : '不包含 ') n.text)
        }
        loop s.nodes.Length-1 {
            i := s.nodes.Length+1-A_Index, n := s.nodes[i]
            if n.active {
                p := n.parent
                flags[p] := s.nodes[p].kind=1 ? flags[p] && flags[i] : flags[p] || flags[i]
            }
        }
        return {ok:!empty && flags[1],empty:empty,details:info}
    }
}
