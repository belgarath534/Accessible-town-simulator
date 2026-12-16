import AVFoundation

/// Plays each world's music on a loop and the short sound effects.
/// Mixes with VoiceOver and other apps instead of stopping them.
final class AudioManager {
    var musicOn = true { didSet { musicOn ? resumeMusic() : stopMusic() } }
    var musicVolume: Float = 0.35 { didSet { music?.volume = musicVolume } }
    var soundsOn = true

    private var music: AVAudioPlayer?
    private var currentSong: String?
    private var effects: [AVAudioPlayer] = []

    init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    func playMusic(_ name: String) {
        guard name != currentSong || music == nil || music?.isPlaying == false else { return }
        currentSong = name
        guard musicOn else { return }
        startSong(name)
    }

    private func startSong(_ name: String) {
        let old = music
        old?.setVolume(0, fadeDuration: 1.0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { old?.stop() }
        guard let url = Bundle.main.url(forResource: name, withExtension: "m4a"),
              let player = try? AVAudioPlayer(contentsOf: url) else { music = nil; return }
        player.numberOfLoops = -1
        player.volume = 0
        player.play()
        player.setVolume(musicVolume, fadeDuration: 1.5)
        music = player
    }

    private func resumeMusic() {
        if let song = currentSong { startSong(song) }
    }

    private func stopMusic() {
        music?.stop()
        music = nil
    }

    func play(_ name: String) {
        guard soundsOn,
              let url = Bundle.main.url(forResource: name, withExtension: "wav"),
              let player = try? AVAudioPlayer(contentsOf: url) else { return }
        effects.removeAll { !$0.isPlaying }
        player.volume = 0.8
        player.play()
        effects.append(player)
    }
}
