import UniformTypeIdentifiers
import AppKit
import SwiftUI
func runChecks(){
 for id in ["com.tencent.meeting","5ZSL2CJU2T.com.dingtalk.meeting","5ZSL2CJU2T.com.dingtalk.meetingbuddy","us.zoom.xos"] {
 let client=clientName(id)!
 var test=QuietSignals(openClients:[client])
 precondition(test.reason(strict:false,monitorMic:true)==nil)
 precondition(test.reason(strict:true,monitorMic:false) != nil)
 test.playing=[client]
 precondition(test.reason(strict:false,monitorMic:false) != nil)
 }
 precondition(clientName("com.alibaba.DingTalkMac")==nil)
 for test in [QuietSignals(mirror:true),QuietSignals(presentation:true),QuietSignals(mic:true),QuietSignals(external:true)]{
 precondition(test.reason(strict:false,monitorMic:true) != nil)
 }
 precondition(QuietSignals(mic:true).reason(strict:false,monitorMic:false)==nil)
 var gate=QuietGate()
 let now=Date()
 precondition(gate.evaluate("会议",at:now) != nil)
 precondition(gate.evaluate(nil,at:now.addingTimeInterval(29)) != nil)
 precondition(gate.evaluate(nil,at:now.addingTimeInterval(30)) == nil)
 var r=Rhythm()
 for _ in 0..<600 {r.advance()}
 precondition(r.next==0 && r.due[0]==0)
 r.reset(.blink,[600,1200,3600])
 for _ in 0..<600 {r.advance()}
 precondition(r.next==1)
 r.due=[0,0,0];precondition(r.next==2)
 r.deferRest(.walk);precondition(r.due==[300,300,300])
 r.enabled=[false,false,false];precondition(r.next==nil)
 let full=Comfort.night(0,23,0.5,true)
 precondition(full.dim==0.12 && full.warm==0.085)
 precondition(Comfort.night(22*60,23,0.5,true).dim==0.06)
 precondition(Comfort.night(420,23,nil,true)==Comfort(dim:0,warm:0))
 precondition(Comfort.night(60,1,0.01,false)==Comfort(dim:0,warm:0))
 precondition(Comfort.night(60,1,nil,false).dim==0.06)
 for h in 0..<24 {for minute in 0..<1440 {
 let e=Comfort.night(minute,h,0.45,true)
 precondition((0...0.12).contains(e.dim) && (0...0.085).contains(e.warm))
 }}
 let custom=Comfort(dim:0.25,warm:0.13)
 func check(_ mode:DisplayMode)->Comfort {mode.resolve(base:0.1,scheduled:full,manual:custom)}
 precondition(check(.office)==Comfort(dim:0.1,warm:0))
 precondition(check(.original)==Comfort(dim:0,warm:0))
 precondition(check(.reading).dim>0.1 && check(.reading).dim<check(.night).dim)
 precondition(check(.adaptive)==check(.night) && check(.manual)==custom)
 MainActor.assumeIsolated {
 let suite="test.blockblind."+UUID().uuidString
 let store=UserDefaults(suiteName:suite)!
 defer {store.removePersistentDomain(forName:suite)}
 let target=FileManager.default.temporaryDirectory.appendingPathComponent(suite+".png")
 let sample=Bundle.main.url(forResource:"Niuniu",withExtension:"png")!
 _=try! CardPicture.save(sample,to:target)
 precondition(NSImage(contentsOf:target) != nil)
 precondition((try? CardPicture.save(target.appendingPathExtension("missing"),to:target)) == nil)
 precondition(NSImage(contentsOf:target) != nil)
 try! CardPicture.reset(target)
 precondition(!FileManager.default.fileExists(atPath:target.path))
 let model=Model(defaults:store)
 precondition(model.auto)
 model.display = .reading
 model.beginPaper();model.draft=0.2;model.recalculate()
 precondition(model.effect==Comfort(dim:0.2,warm:0))
 model.endPaper(false);precondition(model.baseline==0 && model.display == .reading)
 model.beginPaper();model.draft=0.15;model.endPaper(true)
 let restored=Model(defaults:store)
 precondition(restored.auto && restored.baseline==0.15)
 restored.clear();restored.recalculate()
 precondition(restored.effect==Comfort(dim:0,warm:0) && Model(defaults:store).display == .original)
 }
 print("OK");exit(0)
}
