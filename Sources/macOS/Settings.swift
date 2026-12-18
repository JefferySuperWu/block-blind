import UniformTypeIdentifiers
import AppKit
import SwiftUI
@MainActor final class Model:ObservableObject {
 let defaults:UserDefaults
 @Published var info="准备中"
 @Published var times=[600,1200,3600]
 @Published var active=0; @Published var completed=0; @Published var skipped=0; @Published var longest=0; var streak=0
 @Published var intervals=[10,20,60] {didSet{defaults.set(intervals,forKey:"intervals");reset()}}
 @Published var lengths=[5,20,300] {didSet{defaults.set(lengths,forKey:"lengths")}}
 @Published var enabled=[true,true,true] {didSet{defaults.set(enabled,forKey:"enabled");reset()}}
 @Published var custom:NSImage?=NSImage(contentsOf:CardPicture.path)
 @Published var mode=1 {didSet{defaults.set(mode,forKey:"mode")}}
 @Published var idle=true {didSet{defaults.set(idle,forKey:"idle")}}
 @Published var sound=false {didSet{defaults.set(sound,forKey:"sound")}}
 @Published var strict=false {didSet{defaults.set(strict,forKey:"strictQuiet");refresh()}}
 @Published var monitorMic=true {didSet{defaults.set(monitorMic,forKey:"monitorMic");refresh()}}
 @Published var external=false {didSet{defaults.set(external,forKey:"external");refresh()}}
 @Published var display=DisplayMode.adaptive {didSet{defaults.set(display.rawValue,forKey:"displayMode");refresh()}}
 var auto:Bool {display == .adaptive}
 @Published var baseline=0.0 {didSet{defaults.set(baseline,forKey:"paperBase");refresh()}}
 @Published var draft=0.0 {didSet{if calibrating {refresh()}}}
 @Published var calibrating=false {didSet{refresh()}}
 func beginPaper(){draft=baseline;calibrating=true}
 func endPaper(_ save:Bool){
 if save {baseline=draft;display = .adaptive}
 calibrating=false
 }
 @Published var bedtime=23 {didSet{defaults.set(bedtime,forKey:"bedtime");refresh()}}
 @Published var tint=true {didSet{defaults.set(tint,forKey:"nightTint");refresh()}}
 @Published var backlight:Double?
 @Published var effect=Comfort(dim:0,warm:0)
 func clear(){calibrating=false;display = .original}
 func recalculate(){
 if calibrating {effect=Comfort(dim:draft,warm:0);return}
 var scheduled=Comfort(dim:0,warm:0)
 if auto {
 let d=Calendar.current.dateComponents([.hour,.minute],from:Date())
 backlight=backlightLevel()
 scheduled=Comfort.night((d.hour ?? 0)*60+(d.minute ?? 0),bedtime,backlight,tint)
 }
 effect=display.resolve(base:baseline,scheduled:scheduled,manual:Comfort(dim:dim,warm:warmth))
 }
 @Published var dim=0.0 {didSet{defaults.set(dim,forKey:"dim");refresh()}}
 @Published var warmth=0.0 {didSet{defaults.set(warmth,forKey:"warmth");refresh()}}
 var reset:()->Void={}, refresh:()->Void={}, start:(Rest)->Void={_ in}
 var day=Calendar.current.startOfDay(for:Date())
 var periods:[Int]{intervals.map{$0*60}}
 init(defaults:UserDefaults = .standard){
 self.defaults=defaults
 defaults.register(defaults:["monitorMic":true,"idle":true,"mode":1,"bedtime":23,"nightTint":true])
 display=DisplayMode(rawValue:defaults.string(forKey:"displayMode") ?? "") ?? .adaptive
 baseline=min(0.30,max(0,defaults.double(forKey:"paperBase")))
 bedtime=defaults.integer(forKey:"bedtime");tint=defaults.bool(forKey:"nightTint")
 intervals=defaults.array(forKey:"intervals") as? [Int] ?? intervals
 lengths=defaults.array(forKey:"lengths") as? [Int] ?? lengths
 enabled=defaults.array(forKey:"enabled") as? [Bool] ?? enabled
 mode=defaults.integer(forKey:"mode");idle=defaults.bool(forKey:"idle");sound=defaults.bool(forKey:"sound")
 strict=defaults.bool(forKey:"strictQuiet");monitorMic=defaults.bool(forKey:"monitorMic")
 external=defaults.bool(forKey:"external");dim=defaults.double(forKey:"dim");warmth=defaults.double(forKey:"warmth")
 if defaults.object(forKey:"day") as? Date == day {
 active=defaults.integer(forKey:"active");completed=defaults.integer(forKey:"completed");skipped=defaults.integer(forKey:"skipped");longest=defaults.integer(forKey:"longest")
 }
 }
 func save(){
 defaults.set(day,forKey:"day");defaults.set(active,forKey:"active");defaults.set(completed,forKey:"completed");defaults.set(skipped,forKey:"skipped");defaults.set(longest,forKey:"longest")
 }
 func rollover(){
 let now=Calendar.current.startOfDay(for:Date())
 if day != now {day=now;active=0;completed=0;skipped=0;longest=0;streak=0;save()}
 }
}
