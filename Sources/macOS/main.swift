import UniformTypeIdentifiers
import AppKit
import SwiftUI
if CommandLine.arguments.contains("--probe"){var probe=QuietSignals();readActivity(&probe);print("audio status available",probe.audioReady);exit(0)}
if CommandLine.arguments.contains("--test"){runChecks()}
MainActor.assumeIsolated {
let app=NSApplication.shared
if CommandLine.arguments.contains("--preview"){
 let demo=Model();demo.refresh={};demo.recalculate()
 let paper=NSHostingView(rootView:Paper(m:demo))
 paper.setFrameSize(paper.fittingSize)
 let pic=paper.bitmapImageRepForCachingDisplay(in:paper.bounds)!
 paper.cacheDisplay(in:paper.bounds,to:pic)
 try! pic.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"paper.png"))
 let view=NSHostingView(rootView:Dashboard(m:demo))
 view.setFrameSize(view.fittingSize)
 let bitmap=view.bitmapImageRepForCachingDisplay(in:view.bounds)!
 view.cacheDisplay(in:view.bounds,to:bitmap)
 try! bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"dashboard.png"))
 let renderer=ImageRenderer(content:Card(seconds:16,later:{},skip:{}))
 renderer.scale=2
 try! NSBitmapImageRep(cgImage:renderer.cgImage!).representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"preview.png"))
 exit(0)
}
let assistant=Assistant()
app.delegate=assistant
app.setActivationPolicy(.accessory)
app.run()

}
