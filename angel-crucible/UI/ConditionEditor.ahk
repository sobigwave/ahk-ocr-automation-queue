class ConditionEditor {
    __New(editor) {
        this.host := editor, this.ids := Map(), this.current := 0
        this.tv := editor.Add('TreeView','x516 y273 w472 h122 Background1C293C cE5EDF6 +0x20')
        this.tv.OnEvent('ItemSelect',ObjBindMethod(this,'Select'))
        this.kind := editor.Add('DropDownList','x516 y402 w135',['全部满足 · 且','任意满足 · 或'])
        this.text := editor.Add('Edit','x660 y402 w328 Background253448 cFFFFFF','')
        this.text.OnEvent('Change',ObjBindMethod(this,'Sync'))
        this.kind.OnEvent('Change',ObjBindMethod(this,'Sync'))
        editor.Button('x516 y436 w100','＋ 条件',(*)=>this.Insert(3))
        editor.Button('x623 y436 w100','＋ 分组',(*)=>this.Insert(1))
        editor.Button('x730 y436 w90','删除节点',ObjBindMethod(this,'Remove'))
        this.note := editor.Add('Text','x828 y442 w164 c8FA8C6','选分组可添加子条件')
    }
    Label(n) => ['且  ·  全部满足','或  ·  任意满足','包含  ','不包含  '][n.kind] n.text
    Draw(selected:=1) {
        this.current := 0, this.ids := Map(), rev := Map()
        this.tv.Delete()
        for i,n in this.host.draft.nodes {
            if !n.active
                continue
            id := this.tv.Add(this.Label(n), n.parent ? rev[n.parent] : 0,'Expand')
            this.ids[id] := i, rev[i] := id
        }
        this.tv.Modify(rev[selected],'Select Vis')
        this.Select(this.tv,rev[selected])
    }
    Select(tv,id) {
        if !this.ids.Has(id) || id!=tv.GetSelection()
            return
        this.current := 0
        n := this.host.draft.nodes[this.ids[id]]
        this.kind.Delete()
        this.kind.Add(n.kind<=2 ? ['全部满足 · 且','任意满足 · 或'] : ['包含','不包含'])
        this.kind.Choose(n.kind<=2 ? n.kind : n.kind-2)
        this.text.Value := n.text, this.text.Enabled := n.kind>2
        this.current := id
    }
    Sync(*) {
        if !this.current || !this.kind.Value || this.host.app.busy
            return
        n := this.host.draft.nodes[this.ids[this.current]]
        n.kind := (n.kind<=2 ? 0 : 2)+this.kind.Value
        n.text := this.text.Value
        this.tv.Modify(this.current,'',this.Label(n))
        this.host.app.Mark()
    }
    Insert(k) {
        if !this.current
            return
        nodes := this.host.draft.nodes, p := this.ids[this.current]
        if nodes[p].kind>2
            p := nodes[p].parent
        nodes.Push({parent:p,kind:k,text:'',active:1})
        this.Draw(nodes.Length), this.host.app.Mark()
        if k=3
            this.text.Focus()
    }
    Remove(*) {
        if !this.current || (id:=this.ids[this.current])=1
            return
        nodes := this.host.draft.nodes, nodes[id].active := 0
        cleaned := [], remap := Map(0,0)
        for i,n in nodes {
            if n.active && remap.Has(n.parent) {
                n.parent := remap[n.parent]
                cleaned.Push(n), remap[i] := cleaned.Length
            }
        }
        this.host.draft.nodes := cleaned
        this.Draw(),this.host.app.Mark()
    }
}
