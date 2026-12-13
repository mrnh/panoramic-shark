// Spike: does CGSConfigureDisplayEnabled still work, and does CGGetOnlineDisplayList
// still list disabled displays?
// Usage: spike list | spike toggle <displayID> <seconds> | spike enable-all
import CoreGraphics
import Foundation

typealias ConfigureEnabledFn = @convention(c) (CGDisplayConfigRef?, CGDirectDisplayID, Bool) -> CGError

func loadSymbol() -> ConfigureEnabledFn? {
    guard let h = dlopen(nil, RTLD_NOW), let s = dlsym(h, "CGSConfigureDisplayEnabled") else { return nil }
    return unsafeBitCast(s, to: ConfigureEnabledFn.self)
}

func ids(_ f: (UInt32, UnsafeMutablePointer<CGDirectDisplayID>?, UnsafeMutablePointer<UInt32>?) -> CGError) -> [CGDirectDisplayID] {
    var buf = [CGDirectDisplayID](repeating: 0, count: 32); var n: UInt32 = 0
    _ = f(32, &buf, &n); return Array(buf.prefix(Int(n)))
}
func online() -> [CGDirectDisplayID] { ids(CGGetOnlineDisplayList) }
func active() -> [CGDirectDisplayID] { ids(CGGetActiveDisplayList) }

func dump(_ label: String) {
    print("--- \(label)")
    let act = Set(active())
    for d in online() {
        print("  id=\(d) builtin=\(CGDisplayIsBuiltin(d) != 0) active=\(act.contains(d)) main=\(CGDisplayIsMain(d) != 0) \(CGDisplayPixelsWide(d))x\(CGDisplayPixelsHigh(d))")
    }
    print("  online=\(online()) active=\(active())")
}

func set(_ fn: ConfigureEnabledFn, _ d: CGDirectDisplayID, _ on: Bool) -> (CGError, CGError) {
    var cfg: CGDisplayConfigRef?
    let b = CGBeginDisplayConfiguration(&cfg)
    guard b == .success else { return (b, b) }
    let e = fn(cfg, d, on)
    if e != .success { CGCancelDisplayConfiguration(cfg); return (e, e) }
    return (e, CGCompleteDisplayConfiguration(cfg, .forSession))
}

let args = CommandLine.arguments
guard let fn = loadSymbol() else { print("SYMBOL NOT FOUND"); exit(2) }
print("symbol CGSConfigureDisplayEnabled resolved")
var toEnable: [CGDirectDisplayID] = []
func enableAll() { let f = loadSymbol()!; for d in online() { print("enable \(d): \(set(f, d, true))") } }
signal(SIGINT) { _ in enableAll(); exit(130) }
signal(SIGTERM) { _ in enableAll(); exit(143) }

switch args.dropFirst().first {
case "list": dump("now")
case "enable-all": enableAll(); Thread.sleep(forTimeInterval: 2); dump("after enable-all")
case "toggle":
    let d = CGDirectDisplayID(args[2])!, secs = Double(args[3])!
    guard CGDisplayIsBuiltin(d) == 0 || active().count > 1, active().count > 1 else { print("refusing: last active display"); exit(3) }
    dump("before")
    print("disable \(d): \(set(fn, d, false))")
    Thread.sleep(forTimeInterval: secs)
    dump("while disabled")
    print("re-enable \(d): \(set(fn, d, true))")
    Thread.sleep(forTimeInterval: 3)
    dump("after re-enable")
default: print("usage: spike list | toggle <id> <secs> | enable-all")
}
