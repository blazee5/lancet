import CoreGraphics
import Darwin
import Foundation

let args = CommandLine.arguments
let label = args[1], limit = Double(args[2])!, quietFor = 1.0, cap: UInt64 = 9 << 30
var tb = mach_timebase_info_data_t()
mach_timebase_info(&tb)

func now() -> Double { Double(DispatchTime.now().uptimeNanoseconds) / 1e9 }

func tree(_ root: pid_t) -> [pid_t] {
    var out = [root], i = 0
    while i < out.count {
        var kids = [pid_t](repeating: 0, count: 256)
        let n = proc_listchildpids(out[i], &kids, Int32(kids.count * MemoryLayout<pid_t>.size))
        if n > 0 { out += kids.prefix(Int(n)).filter { $0 > 0 && !out.contains($0) } }
        i += 1
    }
    return out
}

func usage(_ pids: [pid_t]) -> (cpu: Double, footprint: UInt64, resident: UInt64) {
    var cpu = 0.0, foot: UInt64 = 0, res: UInt64 = 0
    for p in pids {
        var r = rusage_info_v4()
        let ok = withUnsafeMutablePointer(to: &r) { $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(p, RUSAGE_INFO_V4, $0) } }
        if ok != 0 { continue }
        cpu += Double(r.ri_user_time + r.ri_system_time) * Double(tb.numer) / Double(tb.denom) / 1e9
        foot += r.ri_phys_footprint
        res += r.ri_resident_size
    }
    return (cpu, foot, res)
}

func windowShown(_ pid: pid_t) -> Bool {
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
    return list.contains { w in
        guard (w[kCGWindowOwnerPID as String] as? Int32) == pid, (w[kCGWindowLayer as String] as? Int) == 0,
              let b = w[kCGWindowBounds as String] as? [String: Double] else { return false }
        return b["Width"]! >= 400 && b["Height"]! >= 300
    }
}

let p = Process()
p.executableURL = URL(fileURLWithPath: args[3])
p.arguments = Array(args.dropFirst(4))
p.standardOutput = FileHandle.nullDevice
p.standardError = FileHandle.nullDevice
let t0 = now()
try! p.run()
let pid = p.processIdentifier
var shown = -1.0
while now() - t0 < limit && p.isRunning {
    if windowShown(pid) { shown = now() - t0; break }
    usleep(2000)
}
var samples: [(t: Double, cpu: Double)] = []
var peak: UInt64 = 0, settled = -1.0, last = usage(tree(pid)), stopped = ""
while now() - t0 < limit && p.isRunning {
    last = usage(tree(pid))
    peak = max(peak, last.footprint)
    let t = now() - t0
    samples.append((t, last.cpu))
    if last.footprint > cap { stopped = " over memory cap"; break }
    if let first = samples.last(where: { $0.t <= t - quietFor }), (last.cpu - first.cpu) / (t - first.t) < 0.08 { settled = first.t; break }
    usleep(50000)
}
if p.isRunning { usleep(3_000_000); last = usage(tree(pid)) }
let mb = { (b: UInt64) in String(format: "%.0f", Double(b) / 1048576) }
print(label, "window", String(format: "%.0f", shown * 1000), "ms  settled", settled < 0 ? "no" : String(format: "%.0f ms", settled * 1000),
      " cpu", String(format: "%.2f", last.cpu), "s  footprint", mb(last.footprint), "MB after 3 s  peak", mb(peak), "MB  resident", mb(last.resident), "MB  processes", tree(pid).count, stopped)
let mine = tree(pid)
p.terminate()
for _ in 0..<60 where p.isRunning { usleep(50000) }
for q in mine where kill(q, 0) == 0 { kill(q, SIGKILL) }
