import UniformTypeIdentifiers
import AppKit
import SwiftUI
func rgb(_ n:Int)->Color { Color(red:Double(n>>16)/255, green:Double((n>>8)&255)/255, blue:Double(n&255)/255) }
let ink = rgb(0x244563)
import IOKit

// The backlight control position is not a lux reading.
func backlightLevel()->Double? {
 let service=IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("AppleARMBacklight"))
 guard service != 0 else{return nil}
 defer {IOObjectRelease(service)}
 guard let parameters=IORegistryEntryCreateCFProperty(service,"IODisplayParameters" as CFString,kCFAllocatorDefault,0)?.takeRetainedValue() as? [String:Any],
 let b=parameters["brightness"] as? [String:NSNumber],
 let v=b["value"]?.doubleValue,let low=b["min"]?.doubleValue,let high=b["max"]?.doubleValue,
 high>low,v>=low,v<=high else{return nil}
 return (v-low)/(high-low)
}
struct Comfort:Equatable {
 let dim:Double
 let warm:Double
 static func night(_ minute:Int,_ bedtime:Int,_ level:Double?,_ tint:Bool)->Comfort {
 // Ramp up over two hours before bed, fade out from hour six to hour eight.
 let t=(minute-bedtime*60+1440)%1440
 let fraction=t>=1320 ? Double(t-1320)/120 : min(1,max(0,Double(480-t)/120))
 let fade=fraction*fraction*(3-2*fraction)
 let weight=level.map{max(0,min(1,($0-0.08)/0.25,(0.95-$0)/0.35))} ?? 0.5
 return Comfort(dim:0.12*weight*fade,warm:tint ? 0.085*fade:0)
 }
}
enum DisplayMode:String,CaseIterable {
 case adaptive,office,reading,night,original,manual
 var label:String {
 switch self {
 case .adaptive:return "自动"
 case .office:return "日间办公"
 case .reading:return "舒适阅读"
 case .night:return "夜间护眼"
 case .original:return "原彩"
 case .manual:return "手动"
 }
 }
 func resolve(base:Double,scheduled:Comfort,manual:Comfort)->Comfort {
 func adjusted(_ dim:Double,_ warm:Double)->Comfort {
 Comfort(dim:min(0.45,base+(1-base)*dim),warm:warm)
 }
 switch self {
 case .adaptive:return adjusted(scheduled.dim,scheduled.warm)
 case .office:return adjusted(0,0)
 case .reading:return adjusted(0.06,0.04)
 case .night:return adjusted(0.12,0.085)
 case .original:return Comfort(dim:0,warm:0)
 case .manual:return manual
 }
 }
}
struct Paper:View {
 @ObservedObject var m:Model
 var body:some View {
 VStack(alignment:.leading,spacing:14){
 Label("白纸校准",systemImage:"doc.plaintext").font(.title2.bold())
 Text("在平时的灯光下，把一张白纸放在屏幕旁，避开反光。比较下面白色区域和纸面的明暗，不用追求颜色完全一样。").fixedSize(horizontal:false,vertical:true)
 Color.white.frame(height:240).clipShape(RoundedRectangle(cornerRadius:10))
 HStack{Text("额外调暗");Slider(value:$m.draft,in:0...0.30,step:0.01);Text("\(Int((m.draft*100).rounded()))%").monospacedDigit().frame(width:40)}
 Text("屏幕更亮就向右拖。若已调到 0% 仍偏暗，请用亮度键调亮。校准时暂停防瞎暖色，所有屏幕同步预览。").font(.callout).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
 Text("保存后切回自动模式。办公、阅读和夜间也会使用此基准。").font(.caption).foregroundStyle(.secondary)
 HStack{Button("重置"){m.draft=0};Spacer();Button("取消"){m.endPaper(false)}.keyboardShortcut(.cancelAction);Button("保存并启用自动"){m.endPaper(true)}.keyboardShortcut(.defaultAction)}
 }.padding(24).frame(width:535).background(Color(nsColor:.windowBackgroundColor))
 }
}
struct ComfortControls:View {
 @ObservedObject var m:Model
 var body:some View {
 VStack(alignment:.leading,spacing:9){
 HStack{
 Text("屏幕舒适度").font(.title3.bold())
 Spacer()
 Text("调暗 \(Int((m.effect.dim*100).rounded()))%   暖色 \(Int((m.effect.warm*100).rounded()))%").monospacedDigit().foregroundStyle(.secondary)
 Button("白纸校准…"){m.beginPaper()}
 }
 Picker("屏幕模式",selection:$m.display){
 ForEach(DisplayMode.allCases,id:\.self){k in Text(k.label).tag(k)}
 }.pickerStyle(.segmented).labelsHidden()
 if m.auto {
 HStack{
 Picker("就寝",selection:$m.bedtime){
 ForEach(Array(18...23)+Array(0...5),id:\.self){h in Text(String(format:"%02d:00",h)).tag(h)}
 }.frame(width:138)
 Toggle("夜间暖色",isOn:$m.tint)
 Spacer()
 Button("系统显示设置 ↗"){NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.Displays-Settings.extension")!)}.buttonStyle(.link)
 }
 Text("校准基准 \(Int((m.baseline*100).rounded()))% · 睡前 2 小时渐变 · "+(m.backlight == nil ? "按作息调节":"参考内屏背光")+" · 已开夜览可关闭暖色").font(.caption).foregroundStyle(.secondary)
 } else if m.display == .manual {
 HStack{Label("调暗",systemImage:"moon");Slider(value:$m.dim,in:0...0.45);Label("暖色",systemImage:"sun.max");Slider(value:$m.warmth,in:0...0.28)}
 } else {
 Text(detail).foregroundStyle(.secondary)
 }
 }.frame(height:126,alignment:.top)
 .sheet(isPresented:$m.calibrating,onDismiss:{m.refresh()}){Paper(m:m)}
 }
 var detail:String {
 switch m.display {
 case .office:return "应用白纸校准基准，保持系统色调。环境光调节由系统自动亮度负责。"
 case .reading:return "在校准基准上轻微调暗并添加少量暖色，适合阅读文档。"
 case .night:return "固定调暗并增加暖色。已开启系统夜览时请注意暖色叠加。"
 default:return "关闭防瞎的调暗和暖色叠层，不更改 macOS 原彩显示或夜览。"
 }
 }
}
