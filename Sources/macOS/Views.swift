import UniformTypeIdentifiers
import AppKit
import SwiftUI
enum CardPicture {
 static let original=NSImage(contentsOf:Bundle.main.url(forResource:"Niuniu",withExtension:"png")!)!
 static let path=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("local.jeffery.fangxia/Card.png")
 static func save(_ source:URL,to target:URL)throws->NSImage {
 let options:[CFString:Any]=[kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceCreateThumbnailWithTransform:true,kCGImageSourceThumbnailMaxPixelSize:1440]
 guard let src=CGImageSourceCreateWithURL(source as CFURL,nil),
 let thumbnail=CGImageSourceCreateThumbnailAtIndex(src,0,options as CFDictionary),
 let data=NSBitmapImageRep(cgImage:thumbnail).representation(using:.png,properties:[:]),
 let image=NSImage(data:data) else {throw CocoaError(.fileReadCorruptFile)}
 try FileManager.default.createDirectory(at:target.deletingLastPathComponent(),withIntermediateDirectories:true)
 try data.write(to:target,options:.atomic)
 return image
 }
 static func reset(_ target:URL)throws {
 if FileManager.default.fileExists(atPath:target.path){try FileManager.default.removeItem(at:target)}
 }
}
struct PictureRow:View {
 @ObservedObject var m:Model
 @State private var failed=false
 var body:some View {
 HStack(spacing:10){
 if m.mode==0 {
 Label("轻提示只显示文字和倒计时，不显示图片。",systemImage:"text.alignleft").foregroundStyle(.secondary)
 } else {
 Image(nsImage:m.custom ?? CardPicture.original).resizable().scaledToFill().frame(width:64,height:37).clipShape(RoundedRectangle(cornerRadius:6))
 VStack(alignment:.leading,spacing:3){
 Text(m.custom==nil ? "默认图片 · 妞妞":"自定义图片").font(.callout.bold())
 Text(m.mode==2 ? "所有屏幕变暗，鼠标所在屏显示卡片。":"只显示卡片，不压暗屏幕。").font(.caption).foregroundStyle(.secondary)
 }
 Spacer()
 Button("选择图片…"){
 let picker=NSOpenPanel()
 picker.title="选择卡片图片";picker.prompt="使用图片"
 picker.allowedContentTypes=[.image];picker.allowsMultipleSelection=false;picker.canChooseDirectories=false
 guard picker.runModal() == .OK,let url=picker.url else{return}
 do {m.custom=try CardPicture.save(url,to:CardPicture.path)} catch {failed=true}
 }
 Button("恢复默认"){
 do {try CardPicture.reset(CardPicture.path);m.custom=nil} catch {failed=true}
 }.disabled(m.custom==nil)
 }
 }.frame(height:38).alert("无法更新图片",isPresented:$failed){Button("知道了"){}}
 message:{Text("请检查文件权限，或换一张可正常打开的 PNG、JPEG 或 HEIC 图片。")}
 }
}

struct Dashboard:View {
 @ObservedObject var m:Model
 func metric(_ value:String,_ name:String)->some View {
 VStack(alignment:.leading,spacing:4){Text(value).font(.title2.bold()).monospacedDigit();Text(name).font(.caption).foregroundStyle(.secondary)}.frame(maxWidth:.infinity,alignment:.leading)
 }
 var body:some View {
 VStack(alignment:.leading,spacing:12){
 VStack(alignment:.leading,spacing:19){
 Label(m.info,systemImage:"eye.fill").font(.headline)
 HStack{metric("\(m.active/60) 分","今日计时");metric("\(m.longest/60) 分","最长连续");metric("\(m.completed) 次","倒计时结束");metric("\(m.skipped) 次","跳过")}
 }.padding(20).foregroundStyle(.white).background(LinearGradient(colors:[ink,rgb(0x226e79)],startPoint:.leading,endPoint:.trailing),in:RoundedRectangle(cornerRadius:18))
 HStack{Text("休息计划").font(.title3.bold());Spacer();Text("调整间隔或开关后重新计时").foregroundStyle(.secondary).font(.caption)}
 ForEach(Rest.allCases,id:\.rawValue){kind in
 let i=kind.rawValue
 HStack(spacing:10){
 Toggle("",isOn:$m.enabled[i]).labelsHidden().toggleStyle(.switch).controlSize(.small)
 Label(kind.name,systemImage:kind.icon).frame(width:90,alignment:.leading)
 Text(m.enabled[i] ? clockText(m.times[i]):"关闭").monospacedDigit().foregroundStyle(.secondary).frame(width:60)
 Spacer()
 Picker("",selection:$m.intervals[i]){
 ForEach([[1,5,10,15,20],[1,10,15,20,25,30,40],[1,30,45,60,90,120]][i],id:\.self){v in Text("每 \(v) 分").tag(v)}
 }.labelsHidden().frame(width:96)
 Picker("",selection:$m.lengths[i]){
 ForEach([[5,10,15],[10,20,30,60],[60,180,300,600]][i],id:\.self){v in Text(v<60 ? "\(v) 秒":"\(v/60) 分").tag(v)}
 }.labelsHidden().frame(width:80)
 Button("立即开始"){m.start(kind)}
 }
 }
 Divider()
 HStack{Text("提醒方式").bold();Picker("",selection:$m.mode){Text("轻提示").tag(0);Text("卡片").tag(1);Text("沉浸休息").tag(2)}.labelsHidden().pickerStyle(.segmented);Toggle("结束音",isOn:$m.sound)}
 PictureRow(m:m)
 Toggle("无键鼠操作 2 分钟后暂停，满 5 分钟重置休息计划",isOn:$m.idle)
 HStack{Label("自动免打扰",systemImage:"moon.fill").bold();Spacer();Text("会议音频 · 屏幕镜像 · 全屏演示").font(.caption).foregroundStyle(.secondary)}
 HStack{Toggle("麦克风使用中",isOn:$m.monitorMic);Spacer();Toggle("会议软件运行中",isOn:$m.strict);Spacer();Toggle("外接显示器时",isOn:$m.external)}
 Text("支持钉钉会议、腾讯会议、Zoom。结束后缓冲 30 秒。无声参会可勾选「会议软件运行中」。").font(.caption).foregroundStyle(.secondary)
 Divider()
 ComfortControls(m:m)
 Text("统计依据设备活动和倒计时，无法确认实际用眼或休息。数据仅保存在本机。").font(.caption).foregroundStyle(.secondary)
 }.padding(23).frame(width:600).background(Color(nsColor:.windowBackgroundColor))
 }
}

struct Photo:View {
 let image:NSImage
 var body:some View {
 Image(nsImage:image)
 .resizable().scaledToFill().frame(width:440,height:254).clipped()
 }
}
struct Card: View {
 let seconds:Int
 var kind:Rest = .far
 var total=20
 var compact=false
 var custom:NSImage?=nil
 let later:()->Void
 let skip:()->Void
 var body: some View {
 VStack(spacing:0){
 if !compact {Photo(image:custom ?? CardPicture.original).overlay(alignment:.topLeading){Label("防瞎",systemImage:"eye").font(.headline).foregroundStyle(.white).padding(9).background(ink.opacity(0.65),in:Capsule()).padding(16)}}
 VStack(spacing:10){
 Text(compact || custom != nil ? kind.name:kind.title).font(.system(size:compact ? 17:25,weight:.bold))
 Text(kind.hint).font(.system(size:15)).foregroundStyle(ink.opacity(0.75))
 HStack(spacing:12){
 GeometryReader { g in
 Capsule().fill(ink.opacity(0.1)).overlay(alignment:.leading){Capsule().fill(rgb(0x6f9bbb)).frame(width:g.size.width*Double(seconds)/Double(total))}
 }.frame(height:6)
 Text(clockText(seconds)).monospacedDigit().frame(width:55)
 }.padding(.vertical,9)
 HStack {
 Button("跳过本次",action:skip).foregroundStyle(ink.opacity(0.75))
 Spacer()
 Button(action:later){Text("5 分钟后提醒").padding(.horizontal,19).padding(.vertical,10).background(ink,in:Capsule()).foregroundStyle(.white)}
 }.buttonStyle(.plain)
 }.padding(compact ? 14:26)
 }.frame(width:compact ? 330:440).foregroundStyle(ink).background(rgb(0xfffcf3)).clipShape(RoundedRectangle(cornerRadius:24))
 }
}
