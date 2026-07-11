import AppKit
import Foundation

final class CueSoundPlayer {
    private let startFirst = NSSound(named: NSSound.Name("Pop"))
    private let startSecond = NSSound(named: NSSound.Name("Tink"))
    private let endFirst = NSSound(named: NSSound.Name("Funk"))
    private let endSecond = NSSound(named: NSSound.Name("Tink"))

    func playStart() {
        playPair(first: startFirst, second: startSecond)
    }

    func playEnd() {
        playPair(first: endFirst, second: endSecond)
    }

    private func playPair(first: NSSound?, second: NSSound?) {
        first?.stop()
        second?.stop()
        first?.play()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            second?.play()
        }
    }
}
