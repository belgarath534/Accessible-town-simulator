# Accessible Town Simulator

A town building game for iPhone and iPad, made for VoiceOver first.

Pick a world (Farm Village, Space Colony, Big City or Underwater City). Each one has its own music,
buildings, vehicles, people and events. Then grow your town one day at a time: nothing happens until
you end the day, and VoiceOver reads the news. Grow from a few people to a big town, and build its landmark to win.

## Layout

- `TownSimulator/Model`: the game rules. Plain Swift, no screens, so they run and are tested on any computer.
- `TownSimulator/App`, `TownSimulator/Views`, `TownSimulator/Audio`: the SwiftUI app.
- `TownSimulator/Resources/Sounds`: music by Kevin MacLeod (see `CREDITS.md`) and sound effects made by `tools/make_audio.py`.
- `Tests/TownCoreTests`: rule tests, including a bot that has to win every world.
- `project.yml`: the Xcode project, generated with XcodeGen.
- `.github/workflows/build-check.yml`: on every push, runs the rule tests and builds for iPhone without signing.
- `.github/workflows/testflight.yml` and `fastlane/Fastfile`: signed builds to TestFlight, using the shared
  certificate in the private ios-certificates repo (same as the other games). Push to the `testflight` branch to send one.
  Needs the repo secrets ASC_ISSUER_ID, ASC_KEY_ID, MATCH_PASSWORD and CERTS_REPO_TOKEN (ASC_KEY_P8 is optional),
  and the app made once by hand in App Store Connect with the bundle ID com.accessible.townsimulator.

## Testing the rules

    swift test
