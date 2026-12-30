# Idle Apex: Underground Garage

An idle game for iPhone about building a car garage from nothing. Written in SwiftUI, with all of the art drawn in code and no third-party packages.

## In the game

- **Garage:** tap to work on jobs, earn XP and level up
- **Upgrades:** hire a crew for passive income, buy equipment and improve each car's parts
- **Showroom:** collect ten fictional cars across six tiers
- **Dyno:** a timing mini-game that gives a temporary income boost
- **Scrap yard:** send runners out for crates and salvaged parts
- **Meets:** crowd events and a drag tournament based on reaction time
- **Relocate:** start over in a new place with lasting bonuses

Progress saves automatically, and the garage keeps earning while the app is closed.

## Run it

Open `Apex-Idle-Car-Garage.xcodeproj` in Xcode with the iOS 27 SDK, choose your own team under Signing & Capabilities, and run.

## How it's organized

| Folder | Contents |
|---|---|
| `Game` | Game rules, balance numbers and saved state |
| `Views` | One file per screen, plus the car artwork |
| `Support` | Colors, styling and number formatting |
