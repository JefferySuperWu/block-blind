import UniformTypeIdentifiers
import AppKit
import SwiftUI
func statusEye()->NSImage {
 let icon=NSImage(size:NSSize(width:21,height:18),flipped:true){_ in
 NSColor.black.set()
 let eye=NSBezierPath()
 eye.lineWidth=1.95;eye.lineCapStyle = .round
 eye.move(to:NSPoint(x:2,y:7))
 eye.curve(to:NSPoint(x:18,y:6),controlPoint1:NSPoint(x:6,y:13),controlPoint2:NSPoint(x:14,y:13))
 for (x,y,dx) in [(5.5,10.0,-1.6),(10.0,11.0,0.0),(14.5,9.8,1.6)] {
 eye.move(to:NSPoint(x:x,y:y));eye.line(to:NSPoint(x:x+dx,y:y+2.8))
 }
 eye.stroke()
 let star=NSBezierPath()
 star.move(to:NSPoint(x:12,y:0.8))
 for (x,y) in [(12.9,3.1),(15.2,4.0),(12.9,4.9),(12.0,7.2),(11.1,4.9),(8.8,4.0),(11.1,3.1)] {star.line(to:NSPoint(x:x,y:y))}
 star.close();star.fill();return true
 }
 icon.isTemplate=true
 return icon
}
@MainActor class Assistant:NSObject,NSApplicationDelegate,NSMenuDelegate {
 let item=NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
 let panel=NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
 let m=Model()
 var rhythm=Rhythm()
 var window:NSWindow?
 var shades=[NSWindow](), masks=[NSWindow]()
 var current:Rest?
 var total=20,seconds=0
 var until=Date.distantPast
 var locked=false, sleeping=false, away=false
 var last=Date()
 var external:Bool {m.external}
 var gate=QuietGate()
 var nextProbe=Date.distantPast
 var detected:String?
 func quiet()->String? {
 let now=Date()
 if now<nextProbe {return detected}
 nextProbe=now.addingTimeInterval(0.45)
 let apps=NSWorkspace.shared.runningApplications
 var signals=QuietSignals()
 signals.manual=until>now
 signals.openClients=Set(apps.compactMap{clientName($0.bundleIdentifier ?? "")})
 var count:UInt32=0
 CGGetOnlineDisplayList(0,nil,&count)
 var list=[CGDirectDisplayID](repeating:0,count:Int(count))
 CGGetOnlineDisplayList(count,&list,&count)
 signals.mirror=list.contains{CGDisplayIsInMirrorSet($0) != 0}
 signals.external=external && (NSScreen.screens.count>1 || CGDisplayIsBuiltin(CGMainDisplayID())==0)
 let slides=apps.filter{["com.apple.iWork.Keynote","com.microsoft.Powerpoint"].contains($0.bundleIdentifier ?? "")}
 signals.presentation=presenting(Set(slides.map{$0.processIdentifier}))
 readActivity(&signals)
 detected=gate.evaluate(signals.reason(strict:m.strict,monitorMic:m.monitorMic),at:now)
 return detected
 }
 func applicationDidFinishLaunching(_ notification:Notification){
 let menu=NSMenu();menu.delegate=self;item.menu=menu
 if let button=item.button {
 button.image=statusEye()
 button.imagePosition = .imageLeading
 button.font = .monospacedDigitSystemFont(ofSize:13,weight:.medium)
 button.setAccessibilityLabel("防瞎")
 }
 panel.isOpaque=false;panel.backgroundColor = .clear;panel.level = .floating;panel.hasShadow=true
 panel.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary]
 panel.hidesOnDeactivate=false
 m.start={[weak self] in self?.begin($0)}
 m.reset={[weak self] in self?.restart()}
 m.refresh={[weak self] in self?.nextProbe = .distantPast;self?.paint(); self?.update()}
 let d=DistributedNotificationCenter.default()
 d.addObserver(self,selector:#selector(lock),name:NSNotification.Name("com.apple.screenIsLocked"),object:nil)
 d.addObserver(self,selector:#selector(unlock),name:NSNotification.Name("com.apple.screenIsUnlocked"),object:nil)
 let n=NSWorkspace.shared.notificationCenter
 for name in [NSWorkspace.screensDidSleepNotification,NSWorkspace.willSleepNotification]{n.addObserver(self,selector:#selector(sleep),name:name,object:nil)}
 for name in [NSWorkspace.screensDidWakeNotification,NSWorkspace.didWakeNotification]{n.addObserver(self,selector:#selector(wake),name:name,object:nil)}
 NotificationCenter.default.addObserver(self,selector:#selector(screenChange),name:NSApplication.didChangeScreenParametersNotification,object:nil)
 restart();paint();if blocked==nil {show()}
 let timer=Timer(timeInterval:1,target:self,selector:#selector(tick),userInfo:nil,repeats:true)
 RunLoop.main.add(timer,forMode:.common)
 }
 func applicationWillTerminate(_ notification:Notification){m.save()}
 var awaySince:Date?
 @objc func lock(){locked=true;wentAway()}
 @objc func sleep(){sleeping=true;wentAway()}
 func wentAway(){if awaySince==nil{awaySince=Date()};hide();update()}
 @objc func unlock(){locked=false;returned()}
 @objc func wake(){sleeping=false;returned()}
 func returned(){
 if locked || sleeping{return}
 if let t=awaySince, Date().timeIntervalSince(t)>=300 {restart();m.streak=0}
 awaySince=nil;last=Date();paint();update()
 }
 @objc func screenChange(){nextProbe = .distantPast;hide();shades.forEach{$0.orderOut(nil)};shades=[];paint();update()}
 func layer(_ screen:NSScreen,_ color:NSColor,_ level:NSWindow.Level)->NSWindow{
 let w=NSWindow(contentRect:screen.frame,styleMask:.borderless,backing:.buffered,defer:false)
 w.setFrame(screen.frame,display:false);w.isOpaque=false;w.backgroundColor=color;w.level=level
 w.hasShadow=false;w.ignoresMouseEvents=true;w.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle,.stationary]
 w.orderFrontRegardless();return w
 }
 var lastPaint=Date.distantPast
 func paint(){
 lastPaint=Date()
 m.recalculate()
 let e=m.effect
 let a=e.dim+e.warm*(1-e.dim)
 guard a>0.0001 else{shades.forEach{$0.orderOut(nil)};shades=[];return}
 let v=e.warm*(1-e.dim)/a
 let color=NSColor(srgbRed:v,green:v*0.52,blue:v*0.12,alpha:a)
 if shades.isEmpty {shades=NSScreen.screens.map{layer($0,color,.floating)}}
 else {for shade in shades {shade.backgroundColor=color}}
 }
 @objc func show(){
 if window==nil {
 let w=NSWindow(contentViewController:NSHostingController(rootView:Dashboard(m:m)))
 w.title="防瞎   ·   护眼面板";w.styleMask=[.titled,.closable,.miniaturizable];w.isReleasedWhenClosed=false;w.center();window=w
 }
 NSApp.activate(ignoringOtherApps:true);window?.makeKeyAndOrderFront(nil)
 }
 func menuNeedsUpdate(_ menu:NSMenu){
 menu.removeAllItems()
 func row(_ name:String,_ action:Selector?=nil){
 let r=menu.addItem(withTitle:name,action:action,keyEquivalent:"");r.target=self
 }
 row("打开护眼面板…",#selector(show));row(m.info)
 menu.addItem(.separator())
 for k in Rest.allCases {
 row("立即"+k.name,#selector(manual(_:)));menu.items.last?.tag=k.rawValue
 menu.items.last?.isEnabled=quiet()==nil
 }
 menu.addItem(.separator())
 row(until>Date() ? "结束手动免打扰":"演示免打扰 1 小时",#selector(pause))
 row((external ? "✓ ":"")+"外接屏时始终静默",#selector(toggle))
 row("恢复屏幕原色",#selector(clearTint))
 menu.addItem(.separator());row("退出防瞎",#selector(quit))
 }
 @objc func manual(_ sender:NSMenuItem){if let k=Rest(rawValue:sender.tag){begin(k)}}
 @objc func clearTint(){m.clear()}
 @objc func toggle(){m.external.toggle()}
 @objc func pause(){nextProbe = .distantPast;until=until>Date() ? .distantPast:Date().addingTimeInterval(3600);update()}
 @objc func quit(){NSApp.terminate(nil)}
 func hide(){
 if let k=current {rhythm.due[k.rawValue]=max(60,rhythm.due[k.rawValue])}
 current=nil;panel.orderOut(nil);masks.forEach{$0.orderOut(nil)};masks=[]
 }
 func restart(){hide();rhythm.due=m.periods;rhythm.enabled=m.enabled;update()}
 func finish(_ result:Int){
 guard let k=current else{return}
 hide()
 if result==1 {rhythm.deferRest(k)}
 else {
 rhythm.reset(k,m.periods)
 if result==2 {m.skipped+=1}
 else {m.completed+=1;if k != .blink{m.streak=0};if m.sound && quiet()==nil {NSSound(named:"Glass")?.play()}}
 }
 m.save();update()
 }
 var blocked:String? {locked || sleeping ? "屏幕已锁定或休眠":quiet()}
 func update(){
 var title=""
 if let q=blocked {if current != nil {hide()};m.info="免打扰 · "+q;title+="☾"}
 else if let k=current {m.info=k.name+" · "+clockText(seconds);title+=clockText(seconds)}
 else if away {m.info="离席暂停";title+="Ⅱ"}
 else if let i=rhythm.next {let t=clockText(rhythm.due[i]);m.info="下次"+Rest.allCases[i].name+" · "+t;title+=t}
 else {m.info="自动提醒已关闭"}
 item.button?.title=title;item.button?.toolTip="防瞎 · "+m.info;m.times=rhythm.due
 }
 @objc func tick(){
 m.rollover()
 if m.auto && abs(lastPaint.timeIntervalSinceNow)>=15 && !sleeping && !locked {paint()}
 let now=Date(),gap=now.timeIntervalSince(last);last=now
 let idle=[CGEventType.keyDown,.mouseMoved,.leftMouseDown,.scrollWheel,.rightMouseDown,.leftMouseDragged].map{CGEventSource.secondsSinceLastEventType(.combinedSessionState,eventType:$0)}.min() ?? 0
 away=m.idle && idle>=120 && idle.isFinite
 defer{update()}
 if blocked != nil || m.calibrating {return}
 if gap>=300 {restart();m.streak=0;return}
 if current != nil {seconds-=1;if seconds<=0 {finish(0)}else{render()};return}
 if away {if idle>=300 {rhythm.due=m.periods;m.streak=0};return}
 m.active+=1;m.streak+=1;m.longest=max(m.longest,m.streak)
 if m.active%30==0{m.save()}
 rhythm.advance()
 if let i=rhythm.next,rhythm.due[i]==0 {begin(Rest.allCases[i])}
 }
 func begin(_ k:Rest){
 guard blocked==nil && !m.calibrating else{update();return}
 hide();current=k;total=m.lengths[k.rawValue];seconds=total
 if m.mode==2 {masks=NSScreen.screens.map{layer($0,NSColor.black.withAlphaComponent(0.62),.floating)}}
 render()
 let f=(NSScreen.screens.first{$0.frame.contains(NSEvent.mouseLocation)} ?? NSScreen.main)?.visibleFrame ?? .zero
 let size=panel.frame.size
 panel.setFrameOrigin(m.mode==0 ? NSPoint(x:f.maxX-size.width-18,y:f.maxY-size.height-18):NSPoint(x:f.midX-size.width/2,y:f.midY-size.height/2))
 panel.orderFrontRegardless();update()
 }
 func render(){
 guard let k=current else{return}
 let card=Card(seconds:seconds,kind:k,total:total,compact:m.mode==0,custom:m.custom,later:{[weak self] in self?.finish(1)},skip:{[weak self] in self?.finish(2)})
 if let v=panel.contentView as? NSHostingView<Card>{v.rootView=card;panel.setContentSize(v.fittingSize)}
 else {let v=NSHostingView(rootView:card);panel.contentView=v;panel.setContentSize(v.fittingSize)}
 }
}
