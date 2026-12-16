# Little Worlds

A town building game for iPhone and iPad, made for VoiceOver first.

Pick a world (Farm Village, Space Colony, Big City or Underwater City). Each one has its own music,
buildings, vehicles, people and events. Then grow your town one day at a time: nothing happens until
you end the day, and VoiceOver reads the news. Grow from a few people to a big town, and build its landmark to win.

## Layout

- `LittleWorlds/Model`: the game rules. Plain Swift, no screens, so they run and are tested on any computer.
- `LittleWorlds/App`, `LittleWorlds/Views`, `LittleWorlds/Audio`: the SwiftUI app.
- `LittleWorlds/Resources/Sounds`: music by Kevin MacLeod (see `CREDITS.md`) and sound effects made by `tools/make_audio.py`.
- `Tests/WorldsCoreTests`: rule tests, including a bot that has to win every world.
- `project.yml`: the Xcode project, generated with XcodeGen. `codemagic.yaml` builds it.

## Testing the rules

    swift test
