"""Run the foreground recovery code with a controllable video layer and clock."""
import pathlib
import subprocess
import tempfile

source = (pathlib.Path(__file__).resolve().parents[1] / "YiMu/Player/HGPlayerScreen.swift").read_text()
begin = source.index("    private func rearmSurface()")
end = source.index("    func applyGravity()", begin)
methods = source[begin:end].replace("private func rearmSurface()", "func rearmSurface()")
harness = r'''
import Foundation
import CoreGraphics
struct MainQueue {
    func async(_ run: () -> Void) { run() }
    func asyncAfter(deadline: Double, execute: @escaping () -> Void) { DispatchQueue.jobs[deadline] = execute }
}
extension Double { static func now() -> Double { 0 } }
enum DispatchQueue { static let main = MainQueue(); static var jobs: [Double: () -> Void] = [:] }
enum HGTrace { static func log(_ s: String) {} }
enum State { case active, background }
class UIApplication { static let shared = UIApplication(); var applicationState = State.active }
enum Playback { case paused, playing }
struct Time { let seconds: Double; var isValid = true; static let zero = Time(seconds: 0) }
class AVPlayer {
    var timeControlStatus = Playback.paused
    var seeks = [Double](); var complete: ((Bool) -> Void)?
    func currentTime() -> Time { Time(seconds: 37) }
    func seek(to t: Time, toleranceBefore b: Time, toleranceAfter a: Time, completionHandler: @escaping (Bool) -> Void) {
        precondition(b.seconds == 0 && a.seconds == 0)
        seeks.append(t.seconds); complete = completionHandler
    }
}
enum Gravity { case resizeAspectFill, fit }
class Layer { var player: AVPlayer?; var isReadyForDisplay = true; var videoGravity = Gravity.fit }
class PiP { var active = false; var starting = false }
class Surface {
    let playerLayer = Layer(); var pip: PiP? = PiP(); var arming = false
    var reported: Bool?; var resolved = true; var onReadyForDisplay: ((Bool) -> Void)?
    let bounds = CGRect(x: 0, y: 0, width: 360, height: 640)
    func watchItem() {}; func applyGravity() {}
''' + methods + r'''
}
let p = AVPlayer(), view = Surface()
view.playerLayer.player = p
var ready = [Bool](); view.onReadyForDisplay = { ready.append($0) }
view.rearmSurface()
precondition(p.seeks == [37] && ready == [false])
view.reportReady(); precondition(ready == [false])
p.complete?(true); precondition(ready == [false, true])
p.timeControlStatus = .playing
view.rearmSurface(); precondition(p.seeks.count == 1)
view.playerLayer.isReadyForDisplay = false
view.rearmSurface(); view.playerLayer.isReadyForDisplay = true
DispatchQueue.jobs[0.5]!(); precondition(p.seeks.count == 1)
view.playerLayer.isReadyForDisplay = false
view.rearmSurface(); view.pip?.starting = true
DispatchQueue.jobs[0.5]!(); precondition(p.seeks.count == 1)
view.pip?.starting = false
view.rearmSurface(); DispatchQueue.jobs[0.5]!(); precondition(p.seeks == [37, 37])
view.playerLayer.isReadyForDisplay = true
DispatchQueue.jobs[1.5]!(); precondition(!view.arming && ready.last == true)
print("PASS paused frame, poster lifetime, healthy playing layer, delayed recovery, PiP and timeout")
'''
with tempfile.TemporaryDirectory() as temporary:
    main = pathlib.Path(temporary) / "main.swift"
    main.write_text(harness)
    subprocess.run(["swift", str(main)], check=True)
