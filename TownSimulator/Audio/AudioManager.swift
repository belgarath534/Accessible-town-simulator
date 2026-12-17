import AVFoundation

/// Plays each world's music and the short sound effects.
/// A world with one song loops it; a world with several plays them one after another, over and over.
/// Mixes with VoiceOver and other apps instead of stopping them.
final class AudioManager: NSObject, AVAudioPlayerDelegate {
    var musicOn = true { didSet { musicOn ? resumeMusic() : stopMusic() } }
    var musicVolume: Float = 0.35 { didSet { music?.volume = ambience == nil ? musicVolume : musicVolume * 0.35 } }
    var soundsOn = true

    /// Worlds with more than one song. The rest use the file with the world's own music name.
    private let playlists: [String: [String]] = [
        "music-city": ["music-city-1", "music-city-2"],
    ]

    private var music: AVAudioPlayer?
    private var currentSong: String?
    private var trackIndex = 0
    private var effects: [AVAudioPlayer] = []

    override init() {
        super.init()
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    func playMusic(_ name: String) {
        guard name != currentSong || music == nil || music?.isPlaying == false else { return }
        currentSong = name
        trackIndex = 0
        guard musicOn else { return }
        startTrack(fadeIn: true)
    }

    private var tracks: [String] {
        guard let song = currentSong else { return [] }
        return playlists[song] ?? [song]
    }

    private func startTrack(fadeIn: Bool) {
        let old = music
        old?.delegate = nil
        old?.setVolume(0, fadeDuration: 1.0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { old?.stop() }
        let list = tracks
        guard !list.isEmpty,
              let url = Bundle.main.url(forResource: list[trackIndex % list.count], withExtension: "m4a"),
              let player = try? AVAudioPlayer(contentsOf: url) else { music = nil; return }
        player.numberOfLoops = list.count == 1 ? -1 : 0
        player.delegate = self
        player.volume = fadeIn ? 0 : musicVolume
        player.play()
        if fadeIn { player.setVolume(musicVolume, fadeDuration: 1.5) }
        music = player
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        guard player === music, musicOn else { return }
        trackIndex += 1
        startTrack(fadeIn: false)
    }

    private func resumeMusic() {
        if currentSong != nil { startTrack(fadeIn: true) }
    }

    private func stopMusic() {
        music?.delegate = nil
        music?.stop()
        music = nil
    }

    // MARK: - Ambience inside buildings

    var ambienceOn = true { didSet { if !ambienceOn { stopAmbience() } } }
    var ambienceVolume: Float = 0.6 { didSet { ambience?.volume = ambienceVolume * ambienceLevel } }
    private var ambienceLevel: Float = 1
    private var ambience: AVAudioPlayer?
    private var ambienceName: String?

    /// Loops a building's sounds and turns the music down while you're inside.
    /// `level` scales the ambience volume; `duck` is how loud the music stays underneath.
    /// Weather outside is softer than the inside of a building.
    func playAmbience(_ name: String, level: Float = 1, duck: Float = 0.35) {
        guard ambienceOn else { return }
        if name == ambienceName, ambience?.isPlaying == true { return }
        stopAmbience()
        guard let url = Bundle.main.url(forResource: name, withExtension: "m4a"),
              let player = try? AVAudioPlayer(contentsOf: url) else { return }
        player.numberOfLoops = -1
        player.volume = 0
        player.play()
        player.setVolume(ambienceVolume * level, fadeDuration: 1.0)
        ambience = player
        ambienceName = name
        ambienceLevel = level
        music?.setVolume(musicVolume * duck, fadeDuration: 1.0)
    }

    func stopAmbience() {
        if let old = ambience {
            old.setVolume(0, fadeDuration: 0.8)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { old.stop() }
        }
        ambience = nil
        ambienceName = nil
        music?.setVolume(musicVolume, fadeDuration: 1.0)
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
