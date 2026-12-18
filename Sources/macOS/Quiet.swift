import UniformTypeIdentifiers
import AppKit
import SwiftUI
import CoreAudio

struct QuietSignals {
 var manual=false,mirror=false,external=false,presentation=false
 var openClients=Set<String>(),playing=Set<String>(),mic=false
 var audioReady=true
 func reason(strict:Bool,monitorMic:Bool)->String? {
 if manual{return "手动免打扰"}
 if mirror{return "屏幕镜像"}
 if presentation{return "全屏演示"}
 if external{return "外接显示器"}
 if let client=playing.sorted().first{return client+"音频活动"}
 if monitorMic && mic{return "麦克风使用中"}
 if strict || !audioReady,let c=openClients.sorted().first{return c+"运行中"}
 return nil
 }
}
struct QuietGate {
 var until=Date.distantPast
 mutating func evaluate(_ signal:String?,at now:Date)->String? {
 if let signal {
 if signal=="手动免打扰"{until = .distantPast}
 else {until=now.addingTimeInterval(30)}
 return signal
 }
 if until>now{return "恢复倒计时 "+clockText(Int(ceil(until.timeIntervalSince(now))))}
 return nil
 }
}
func clientName(_ id:String)->String? {
 let s=id.lowercased()
 if s=="com.tencent.meeting" || s.hasPrefix("com.tencent.meeting.") || s.contains("wemeet"){return "腾讯会议"}
 if s.contains("com.dingtalk.meeting"){return "钉钉会议"}
 if s=="us.zoom.xos" || s.hasPrefix("us.zoom.xos."){return "Zoom"}
 return nil
}
func audioFlag(_ object:AudioObjectID,_ selector:AudioObjectPropertySelector)->UInt32? {
 var a=AudioObjectPropertyAddress(mSelector:selector,mScope:kAudioObjectPropertyScopeGlobal,mElement:kAudioObjectPropertyElementMain)
 var value:UInt32=0,size:UInt32=4
 guard AudioObjectGetPropertyData(object,&a,0,nil,&size,&value)==noErr else{return nil}
 return value
}
func readActivity(_ state:inout QuietSignals){
 let system=AudioObjectID(kAudioObjectSystemObject)
 var p=AudioObjectPropertyAddress(mSelector:kAudioHardwarePropertyProcessObjectList,mScope:kAudioObjectPropertyScopeGlobal,mElement:kAudioObjectPropertyElementMain)
 var bytes:UInt32=0
 state.audioReady=false
 guard AudioObjectGetPropertyDataSize(system,&p,0,nil,&bytes)==noErr else{return}
 if bytes==0 {state.audioReady=true;return}
 var ids=[AudioObjectID](repeating:0,count:Int(bytes)/4)
 let result=ids.withUnsafeMutableBytes{AudioObjectGetPropertyData(system,&p,0,nil,&bytes,$0.baseAddress!)}
 guard result==noErr else{return}
 for object in ids.prefix(Int(bytes)/4) {
 guard let input=audioFlag(object,kAudioProcessPropertyIsRunningInput),let output=audioFlag(object,kAudioProcessPropertyIsRunningOutput) else{continue}
 state.audioReady=true
 if input != 0 {state.mic=true}
 guard input != 0 || output != 0,let pid=audioFlag(object,kAudioProcessPropertyPID),
 let app=NSRunningApplication(processIdentifier:pid_t(bitPattern:pid)) else{continue}
 let id=app.bundleIdentifier ?? ""
 let path=app.bundleURL?.path ?? ""
 if let name=clientName(id){state.playing.insert(name)}
 else if path.contains("/TencentMeeting.app/"){state.playing.insert("腾讯会议")}
 else if path.contains("/zoom.us.app/"){state.playing.insert("Zoom")}
 else if path.contains("/DingMeeting.app/") || (id=="com.alibaba.DingTalkMac" && input != 0){state.playing.insert("钉钉会议")}
 }
}
func presenting(_ pids:Set<pid_t>)->Bool {
 guard !pids.isEmpty,let windows=CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],kCGNullWindowID) as? [[String:Any]] else{return false}
 let sizes=NSScreen.screens.map{$0.frame.size}
 return windows.contains{w in
 guard let pid=w[kCGWindowOwnerPID as String] as? Int32,pids.contains(pid),
 let b=w[kCGWindowBounds as String] as? [String:Double],let width=b["Width"],let height=b["Height"] else{return false}
 return sizes.contains{abs($0.width-width)<3 && abs($0.height-height)<3}
 }
}
