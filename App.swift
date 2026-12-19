import AppKit
import SwiftUI
import UniformTypeIdentifiers
import CoreGraphics

final class CatView:NSView {
    var motion=Motion()
    var menuForCat:(()->NSMenu)?
    var runPet:(()->Void)?
    var dragOrigin:CGPoint?
    var receivePhoto:((URL)->Void)?
    func incoming(_ s:NSDraggingInfo)->URL? {
        let opts:[NSPasteboard.ReadingOptionKey:Any]=[.urlReadingFileURLsOnly:true,.urlReadingContentsConformToTypes:[UTType.image.identifier]]
        return (s.draggingPasteboard.readObjects(forClasses:[NSURL.self],options:opts) as? [URL])?.first
    }
    override func draggingEntered(_ s:NSDraggingInfo)->NSDragOperation {incoming(s) == nil ? []:.copy}
    override func performDragOperation(_ s:NSDraggingInfo)->Bool {
        guard let url=incoming(s) else {return false}
        DispatchQueue.main.async { [weak self] in self?.receivePhoto?(url) }
        return true
    }
    override var isFlipped:Bool { true }
    override var isOpaque:Bool { false }
    override func acceptsFirstMouse(for event:NSEvent?)->Bool { true }
    override func draw(_ dirtyRect:NSRect) {
        guard let g=NSGraphicsContext.current?.cgContext else {return}
        g.saveGState()
        g.clear(bounds)
        g.scaleBy(x:bounds.width/400,y:bounds.height/330)
        g.translateBy(x:0,y:6)
        Painter(g,motion).draw()
        g.restoreGState()
    }
    override func mouseDown(with event:NSEvent){
        if event.clickCount==2 { runPet?(); dragOrigin=nil; return }
        guard let w=window else{return}
        let p=NSEvent.mouseLocation
        dragOrigin=point(p.x-w.frame.minX,p.y-w.frame.minY)
    }
    override func mouseDragged(with event:NSEvent){
        guard let offset=dragOrigin, let w=window else{return}
        let p=NSEvent.mouseLocation
        w.setFrameOrigin(point(p.x-offset.x,p.y-offset.y))
    }
    override func mouseUp(with event:NSEvent){dragOrigin=nil}
    override func rightMouseDown(with event:NSEvent){
        if let menu=menuForCat?() {NSMenu.popUpContextMenu(menu,with:event,for:self)}
    }
}

@MainActor
final class Desktop:NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    var personal:[Look]=[]
    var editor:NSWindow?
    let prefs=UserDefaults.standard
    func remember(){
        prefs.set(view.motion.cat.id,forKey:"DeskCatSelected")
        if let bytes=try? JSONEncoder().encode(personal){ prefs.set(bytes,forKey:"DeskCatLooks") }
    }
    func restore(){
        if let data=prefs.data(forKey:"DeskCatLooks"),
           let saved=try? JSONDecoder().decode([Look].self,from:data){personal=saved}
        if let id=prefs.string(forKey:"DeskCatSelected"),let cat=(personal+Look.cats).first(where:{$0.id==id}) {
            view.motion.select(cat)
        }
        view.motion.lettersOn = !prefs.bool(forKey:"DeskCatHideLetters")
        view.motion.alwaysDesk=prefs.bool(forKey:"DeskCatDesk")
        view.motion.autoPlay = !prefs.bool(forKey:"DeskCatQuiet")
    }
    @objc func importPhoto(){
        NSApp.activate(ignoringOtherApps:true)
        if let e=editor,e.isVisible {e.makeKeyAndOrderFront(nil);return}
        let open=NSOpenPanel()
        open.title="选择小猫正面照片"
        open.message="一张能看清双眼和鼻尖的照片效果最好。照片只在本机处理。"
        open.allowedContentTypes=[.image];open.canChooseDirectories=false
        if open.runModal() == .OK,let url=open.url { showStudio(url) }
    }
    func showStudio(_ url:URL) {
        NSApp.activate(ignoringOtherApps:true)
        if let e=editor,e.isVisible {e.makeKeyAndOrderFront(nil);return}
        let root=Studio(file:url,onSave:{ [weak self] cat in
            guard let self else{return}
            self.personal.insert(cat,at:0)
            self.view.motion.select(cat)
            self.remember();self.editor?.close()
            if !self.panel.isVisible {self.toggle()}
            self.view.motion.perform(.rub)
        },onCancel:{ [weak self] in self?.editor?.close() })
        let window=NSWindow(contentRect:NSRect(x:0,y:0,width:748,height:542),styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false)
        window.title="同桌猫  ·  照片变桌宠"
        window.isReleasedWhenClosed=false;window.delegate=self
        window.contentView=NSHostingView(rootView:root)
        editor=window
        panel.level = .normal
        window.center();window.makeKeyAndOrderFront(nil)
    }
    func windowWillClose(_ notification:Notification) {
        if let w=notification.object as? NSWindow,w===editor {editor=nil;panel.level = .floating}
    }
    @objc func removeCurrent(){
        let current=view.motion.cat
        guard personal.contains(where:{$0.id==current.id}) else{return}
        NSApp.activate(ignoringOtherApps:true)
        let d=NSAlert()
        d.messageText="删除「"+current.name+"」？"
        d.informativeText="将移除这个卡通形象。原始照片和已导出的图片不受影响。"
        d.addButton(withTitle:"取消");d.addButton(withTitle:"删除")
        if d.runModal() == .alertSecondButtonReturn {
            personal.removeAll{$0.id==current.id}
            view.motion.select(Look.cats[0]);remember()
        }
    }
    @objc func exportCurrent(){exportCat(view.motion.cat)}
    @objc func lettersSetting(){
        view.motion.lettersOn.toggle()
        if !view.motion.lettersOn {view.motion.letters.removeAll()}
        prefs.set(!view.motion.lettersOn,forKey:"DeskCatHideLetters")
        view.needsDisplay=true
    }
    @objc func deskSetting(){
        view.motion.alwaysDesk.toggle()
        prefs.set(view.motion.alwaysDesk,forKey:"DeskCatDesk")
    }
    @objc func idleSetting(){
        view.motion.autoPlay.toggle()
        prefs.set(!view.motion.autoPlay,forKey:"DeskCatQuiet")
    }
    @objc func act(_ sender:NSMenuItem){
        guard let action=Trick(rawValue:sender.tag) else{return}
        if !panel.isVisible {toggle()}
        view.motion.perform(action)
    }
    var panel:NSPanel!
    var status:NSStatusItem!
    let view=CatView()
    var paused=false
    var size=1
    let widths:[F]=[152,220,320]
    var timer:Timer?
    var previousKeys:UInt32=0, previousClicks:UInt32=0
    var previousPoint=CGPoint.zero
    var lastTick:TimeInterval=0, lastPaint:TimeInterval=0

    func applicationDidFinishLaunching(_ notification:Notification){
        guard let screen=NSScreen.main else {NSApp.terminate(nil);return}
        let w=widths[size]
        let frame=NSRect(x:0,y:0,width:w,height:w*330/400)
        panel=NSPanel(contentRect:frame,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        panel.isFloatingPanel=true
        panel.level = .floating
        panel.isReleasedWhenClosed=false
        panel.isOpaque=false
        panel.backgroundColor = .clear
        panel.hasShadow=false
        panel.hidesOnDeactivate=false
        panel.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        panel.animationBehavior = .none
        restore()
        view.registerForDraggedTypes([.fileURL])
        view.receivePhoto={ [weak self] url in self?.showStudio(url) }
        view.frame=frame
        view.autoresizingMask=[.width,.height]
        view.wantsLayer=true
        view.motion.reduced=NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        view.runPet={ [weak self] in self?.pet() }
        view.menuForCat={ [weak self] in self?.makeMenu() ?? NSMenu() }
        panel.contentView=view
        status=NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        status.button?.image=NSImage(systemSymbolName:"pawprint.fill",accessibilityDescription:"同桌猫")
        status.button?.toolTip="同桌猫 · 点这里换猫、暂停或退出"
        if status.button?.image == nil {status.button?.title="猫"}
        let menu=NSMenu();menu.delegate=self
        status.menu=menu
        place(screen)
        panel.orderFrontRegardless()
        start()
    }

    func place(_ screen:NSScreen) {
        let f=screen.visibleFrame
        panel.setFrameOrigin(point(f.maxX-panel.frame.width-10,f.minY+8))
    }
    // Read event counts only, never the underlying keyboard events.
    var keys:UInt32 { CGEventSource.counterForEventType(.combinedSessionState,eventType:.keyDown) }
    var clicks:UInt32 { CGEventSource.counterForEventType(.combinedSessionState,eventType:.leftMouseDown) &+ CGEventSource.counterForEventType(.combinedSessionState,eventType:.rightMouseDown) }
    func start(){
        timer?.invalidate();timer=nil
        guard panel.isVisible else{return}
        if !paused {
            previousKeys=keys;previousClicks=clicks;previousPoint=NSEvent.mouseLocation
        }
        lastTick=ProcessInfo.processInfo.systemUptime
        let t=Timer(timeInterval:1.0/30,target:self,selector:#selector(tick),userInfo:nil,repeats:true)
        t.tolerance=0.004
        RunLoop.main.add(t,forMode:.common)
        timer=t
    }
    @objc func tick(){
        let now=ProcessInfo.processInfo.systemUptime
        let dt=min(0.2,max(0,now-lastTick));lastTick=now
        var m=view.motion
        if !paused {
            let k=keys, p=NSEvent.mouseLocation, n=clicks
            if p != previousPoint || n != previousClicks {
                if let screen=NSScreen.screens.first(where:{$0.frame.contains(p)}) ?? panel.screen {
                    let f=screen.frame
                    m.point(point(2*(p.x-f.midX)/f.width,2*(f.midY-p.y)/f.height),click:n != previousClicks)
                }
            }
            if k != previousKeys {
                m.type()
                if k &- previousKeys > 1 { m.type() }
            }
            previousKeys=k;previousClicks=n;previousPoint=p
        }
        m.step(dt)
        view.motion=m
        if m.busy || now-lastPaint >= (m.reduced ? 0.5:0.08) {
            lastPaint=now
            view.needsDisplay=true
        }
    }
    func menuNeedsUpdate(_ menu:NSMenu){
        menu.removeAllItems()
        let items=makeMenu()
        for action in items.items {items.removeItem(action);menu.addItem(action)}
    }
    func makeMenu()->NSMenu {
        let menu=NSMenu()
        func item(_ name:String,_ callback:Selector,_ tag:Int=0,_ selected:Bool=false){
            let action=NSMenuItem(title:name,action:callback,keyEquivalent:"")
            action.target=self;action.tag=tag
            action.state=selected ? .on : .off
            menu.addItem(action)
        }
        item("喂猫条",#selector(act(_:)),Trick.treat.rawValue)
        menu.items.last?.image=NSImage(systemSymbolName:"heart.fill",accessibilityDescription:nil)
        item("投放罐头",#selector(act(_:)),Trick.can.rawValue)
        menu.items.last?.image=NSImage(systemSymbolName:"fish.fill",accessibilityDescription:nil)
        menu.addItem(.separator())
        item("用照片生成我家猫…",#selector(importPhoto))
        item("导出透明 PNG…",#selector(exportCurrent))
        if personal.contains(where:{$0.id==view.motion.cat.id}) {item("删除当前自定义猫…",#selector(removeCurrent))}
        func submenu(_ name:String,_ names:[String],_ selected:Int?,_ action:Selector,_ offset:Int=0){
            let link=NSMenuItem(title:name,action:nil,keyEquivalent:"")
            let sub=NSMenu(title:name)
            for (i,label) in names.enumerated(){
                let it=NSMenuItem(title:label,action:action,keyEquivalent:"")
                it.target=self;it.tag=i+offset;it.state=selected==i ? .on:.off
                sub.addItem(it)
            }
            link.submenu=sub;menu.addItem(link)
        }
        menu.addItem(.separator())
        if !personal.isEmpty {
            submenu("我家小猫",personal.map{$0.name},personal.firstIndex{$0.id==view.motion.cat.id},#selector(choose(_:)),Look.cats.count)
        }
        submenu("换一只猫",Look.cats.map{$0.name},Look.cats.firstIndex{$0.id==view.motion.cat.id},#selector(choose(_:)))
        submenu("表情动作",Trick.allCases.filter{!$0.food}.map{$0.name},nil,#selector(act(_:)))
        item("空闲时表演",#selector(idleSetting),0,view.motion.autoPlay)
        item("打字飘字",#selector(lettersSetting),0,view.motion.lettersOn)
        item("常驻键盘",#selector(deskSetting),0,view.motion.alwaysDesk)
        menu.addItem(.separator())

        item(paused ? "恢复键鼠跟随":"暂停键鼠跟随",#selector(pauseSync))
        item("鼠标穿透",#selector(passThrough),0,panel.ignoresMouseEvents)
        menu.addItem(.separator())
        for (n,title) in ["小号","中号","大号"].enumerated(){item(title,#selector(resize(_:)),n,n==size)}
        item("回到右下角",#selector(reset))
        menu.addItem(.separator())
        item(panel.isVisible ? "隐藏小猫":"显示小猫",#selector(toggle))
        item("退出同桌猫",#selector(quit))
        return menu
    }
    @objc func choose(_ sender:NSMenuItem){
        let cats=Look.cats+personal
        guard cats.indices.contains(sender.tag) else{return}
        view.motion.select(cats[sender.tag]);remember()
        pet()
    }
    @objc func pet(){
        if !panel.isVisible {toggle()}
        view.motion.pet()
        view.needsDisplay=true
    }
    @objc func pauseSync(){paused.toggle();start()}
    @objc func passThrough(){panel.ignoresMouseEvents.toggle()}
    @objc func resize(_ sender:NSMenuItem){
        let f=panel.frame,w=widths[sender.tag],h=w*330/400
        let area=(panel.screen ?? NSScreen.main)?.visibleFrame ?? f
        let x=max(area.minX,min(area.maxX-w,f.midX-w/2))
        let y=max(area.minY,min(area.maxY-h,f.minY))
        size=sender.tag
        panel.setFrame(NSRect(x:x,y:y,width:w,height:h),display:true)
        view.needsDisplay=true
    }
    @objc func reset(){if let screen=NSScreen.main {place(screen)}; if !panel.isVisible {toggle()}}
    @objc func toggle(){
        if panel.isVisible {panel.orderOut(nil)} else {panel.orderFrontRegardless()}
        start()
    }
    @objc func quit(){timer?.invalidate();NSApp.terminate(nil)}
}

@main struct DeskCat {
    static func main(){
        let app=NSApplication.shared
        let delegate=Desktop()
        app.setActivationPolicy(.accessory)
        app.delegate=delegate
        withExtendedLifetime(delegate){ app.run() }
    }
}
