import Foundation
enum Rest:Int,CaseIterable {
 case blink, far, walk
 var name:String {["完整眨眼","远眺放松","起身休息"][rawValue]}
 var title:String {["跟妞妞一起眨眨眼","妞妞喊你看远一点","起身走一走吧"][rawValue]}
 var hint:String {["轻轻闭眼，再自然睁开，重复几次。","找个 6 米外的目标，放松看看远处。","离开屏幕，舒展肩背，喝口水。"][rawValue]}
 var icon:String {["eye","mountain.2","figure.walk"][rawValue]}
}
func clockText(_ seconds:Int)->String { String(format:"%02d:%02d",seconds/60,seconds%60) }
struct Rhythm {
 var due=[600,1200,3600]
 var enabled=[true,true,true]
 var next:Int? {due.indices.filter{enabled[$0]}.min{due[$0]==due[$1] ? $0>$1 : due[$0]<due[$1]}}
 mutating func reset(_ kind:Rest,_ intervals:[Int]){
 for i in 0...kind.rawValue {due[i]=intervals[i]}
 }
 mutating func advance(){
 for i in due.indices where enabled[i] {due[i]=max(0,due[i]-1)}
 }
 mutating func deferRest(_ kind:Rest){
 for i in 0...kind.rawValue {due[i]=max(due[i],300)}
 }
}
