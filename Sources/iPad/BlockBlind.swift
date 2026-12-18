import SwiftUI
import UserNotifications
import Combine

@main
struct BlockBlindApp: App {
    var body: some Scene { WindowGroup { Practice() } }
}

struct Practice: View {
    @Environment(\.scenePhase) private var phase
    @State private var plan = Rhythm()
    @State private var current: Rest?
    @State private var remaining = 0
    @State private var paused = false
    @State private var background = false
    @State private var scheduledAt: Date?
    @State private var notice = "离开应用时暂停，开启通知可提醒下一次休息。"
    @State private var notifications = false
    private let pulse = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let periods = [600,1200,3600]
    private let durations = [5,20,300]
    private let center = UNUserNotificationCenter.current()
    private let token = "next-break"

    var body: some View {
        ZStack {
            Color(red:0.94,green:0.97,blue:0.97).ignoresSafeArea()
            ScrollView {
                VStack(spacing:22) {
                    HStack {
                        Label("防瞎",systemImage:"eye").font(.title.bold())
                        Spacer()
                        Button(paused ? "继续计时":"暂停计时"){ paused.toggle() }
                            .disabled(current != nil)
                    }
                    Image("Niuniu",bundle:.module).resizable().scaledToFill()
                        .frame(maxWidth:.infinity).frame(height:240).clipped()
                        .clipShape(RoundedRectangle(cornerRadius:28))
                    if let k = current {
                        Text(k.title).font(.title.bold())
                        Text(k.hint).font(.title3)
                        counter(remaining)
                        HStack {
                            Button("5 分钟后提醒"){ finish(k,true) }
                            Button("跳过本次"){ finish(k,false) }
                        }.buttonStyle(.bordered)
                    } else {
                        if let next = plan.next {
                            Text(paused ? "已暂停":"下一次 · "+Rest.allCases[next].name)
                            counter(plan.due[next])
                        }
                        ForEach(Rest.allCases,id:\.rawValue){ k in
                            HStack {
                                Label(k.name,systemImage:k.icon).font(.headline)
                                Spacer()
                                Text(clockText(plan.due[k.rawValue])).monospacedDigit()
                                Button("立即开始"){ begin(k) }.buttonStyle(.bordered)
                            }
                        }
                        Divider()
                        Toggle("离开应用后提醒下一次休息",isOn:$notifications)
                            .onChange(of:notifications) { _, enabled in
                                guard enabled else {
                                    center.removePendingNotificationRequests(withIdentifiers:[token])
                                    notice="离开应用时暂停。";return
                                }
                                Task { @MainActor in
                                    let ok = (try? await center.requestAuthorization(options:[.alert,.sound])) ?? false
                                    notifications=ok
                                    notice=ok ? "切到后台后仅提醒下一次，返回后继续计时。":"未获得通知权限，请在系统设置中开启。"
                                }
                            }
                        Text(notice).font(.footnote).foregroundStyle(.secondary)
                    }
                }.padding(28).frame(maxWidth:670)
            }
        }.preferredColorScheme(.light).tint(.teal)
        .onReceive(pulse){ _ in
            guard phase == .active && !paused && !background else {return}
            if let k=current {
                remaining-=1
                if remaining<=0 {finish(k,false)}
            } else {
                plan.advance()
                if let i=plan.next,plan.due[i]==0 {begin(Rest.allCases[i])}
            }
        }
        .onChange(of:phase){ _, value in
            if value == .background && !background {
                background=true
                guard notifications && !paused && current == nil,let i=plan.next else{return}
                scheduledAt=Date()
                let content=UNMutableNotificationContent()
                content.title=Rest.allCases[i].name
                content.body=Rest.allCases[i].hint
                content.sound = .default
                let trigger=UNTimeIntervalNotificationTrigger(timeInterval:Double(max(1,plan.due[i])),repeats:false)
                center.add(UNNotificationRequest(identifier:token,content:content,trigger:trigger),withCompletionHandler:nil)
            } else if value == .active && background {
                background=false
                center.removePendingNotificationRequests(withIdentifiers:[token])
                if let date=scheduledAt,let i=plan.next {
                    let elapsed=min(plan.due[i],max(0,Int(Date().timeIntervalSince(date))))
                    plan.due=plan.due.map{max(0,$0-elapsed)}
                    if plan.due[i]==0 {begin(Rest.allCases[i])}
                }
                scheduledAt=nil
            }
        }
    }
    func counter(_ n:Int)->some View {
        Text(clockText(n)).font(.system(size:64,weight:.semibold,design:.rounded))
            .monospacedDigit().foregroundStyle(Color(red:0.12,green:0.31,blue:0.40))
    }
    func begin(_ k:Rest){current=k;remaining=durations[k.rawValue]}
    func finish(_ k:Rest,_ later:Bool){
        if later {plan.deferRest(k)} else {plan.reset(k,periods)}
        current=nil
    }
}
