import SwiftUI

// All static game content lives here: cars, jobs, crew, equipment, yards and events.
// Tweak numbers in this file to rebalance the economy.

// MARK: - Rarity (salvaged parts)

enum Rarity: Int, Codable, CaseIterable {
    case common, rare, epic, legendary

    var name: String { ["Common", "Rare", "Epic", "Legendary"][rawValue] }
    var color: Color { [Color(white: 0.78), Neon.cyan, Neon.purple, Neon.amber][rawValue] }
    /// Free part levels granted when a salvaged part of this rarity is fitted.
    var levels: Int { [1, 2, 3, 5][rawValue] }
    /// Scrap cash from a crate, as a multiple of the yard's runner fee.
    var scrapFactor: Double { [0.4, 0.8, 1.5, 4][rawValue] }
}

// MARK: - Cars

enum CarTier: Int, CaseIterable {
    case daily, street, drift, track, supercar, hypercar

    var name: String {
        ["Daily Driver", "Street Build", "Drift Missile", "Track Weapon", "Supercar", "Hypercar"][rawValue]
    }
    var rarity: String { ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic"][rawValue] }
    var color: Color {
        [Color(white: 0.78), Neon.lime, Neon.cyan, Neon.purple, Neon.amber, Neon.pink][rawValue]
    }
    /// Permanent bonus to all income for owning a car of this tier.
    var collectionBonus: Double { [0.02, 0.05, 0.10, 0.20, 0.40, 1.0][rawValue] }
    var repPerSec: Double { [0, 0.02, 0.08, 0.3, 1, 4][rawValue] }
}

enum BodyStyle {
    case hatch, wagon, roadster, coupe, muscle, wedge, hyper
}

struct CarDef: Identifiable {
    let id: String
    let name: String
    let tagline: String
    let tier: CarTier
    let style: BodyStyle
    let wing: Bool
    let paint: Color
    let glow: Color
    let price: Double
    let repReq: Double
    /// Passive showroom income per second before part bonuses.
    let exhibition: Double
    let tapMult: Double
    let partBaseCost: Double
}

enum PartCategory: String, Codable, CaseIterable, Identifiable {
    case intake, exhaust, turbo, suspension, brakes, internals, bodyKit

    var id: String { rawValue }

    var name: String {
        switch self {
        case .intake: "Cold Air Intake"
        case .exhaust: "Exhaust System"
        case .turbo: "Turbo Kit"
        case .suspension: "Suspension Kit"
        case .brakes: "Big Brake Kit"
        case .internals: "Forged Internals"
        case .bodyKit: "Body & Aero"
        }
    }

    var salvageName: String {
        switch self {
        case .intake: "Velocity Stack Intake"
        case .exhaust: "Stainless Cat-Back"
        case .turbo: "Bolt-On Turbo"
        case .suspension: "Coilover Set"
        case .brakes: "6-Pot Caliper Set"
        case .internals: "Forged Piston Set"
        case .bodyKit: "Vintage Body Panel"
        }
    }

    var icon: String {
        switch self {
        case .intake: "wind"
        case .exhaust: "flame.fill"
        case .turbo: "tornado"
        case .suspension: "arrow.up.and.down"
        case .brakes: "circle.circle.fill"
        case .internals: "gearshape.2.fill"
        case .bodyKit: "car.side.fill"
        }
    }

    var costFactor: Double {
        switch self {
        case .intake: 1
        case .exhaust: 1.3
        case .brakes: 1.5
        case .suspension: 1.8
        case .bodyKit: 2.2
        case .turbo: 3
        case .internals: 4
        }
    }
}

// MARK: - Jobs (active tapping)

struct JobStep {
    let name: String
    /// Hot-spot position, normalised inside the car's frame (car faces right).
    let spot: CGPoint
}

struct JobDef: Identifiable {
    let id: String
    let name: String
    let icon: String
    let unlockLevel: Int
    let taps: Int
    /// Completion bonus as a multiple of the current tap value.
    let bonusMult: Double
    let xp: Double
    let rep: Double
    let steps: [JobStep]
}

// MARK: - Crew (passive income)

struct MechanicDef: Identifiable {
    let id: String
    let name: String
    let blurb: String
    let icon: String
    let baseCost: Double
    let baseIncome: Double
}

// MARK: - Shop equipment

enum EquipID: String, CaseIterable {
    case airTools, lift, balancer, roof, scanner, dyno, lounge, salvage
}

struct EquipmentDef: Identifiable {
    let id: EquipID
    let name: String
    let blurb: String
    let icon: String
    let baseCost: Double
    let growth: Double
    let maxLevel: Int
}

// MARK: - Scrap yards

struct YardDef: Identifiable {
    let id: String
    let name: String
    let blurb: String
    let unlockLevel: Int
    let duration: Double
    let baseFee: Double
    /// Fee also scales with income so runs stay meaningful late-game.
    let feeSeconds: Double
    /// Chance of common / rare / epic / legendary.
    let odds: [Double]
}

// MARK: - Meets & events

enum EventKind { case hype, drag }

struct EventDef: Identifiable {
    let id: String
    let name: String
    let blurb: String
    let icon: String
    let kind: EventKind
    let color: Color
    let repReq: Double
    let cooldown: Double
    let minCash: Double
    let incomeSeconds: Double
    let tapEquivalent: Double
    let rep: Double
    let maxCrates: Int
    let crateYard: String
}

// MARK: - Content tables

enum GameData {
    private static func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    static let cars: [CarDef] = [
        CarDef(id: "mako", name: "Mako Hatch '92", tagline: "Leaky, rusty, and all yours.",
               tier: .daily, style: .hatch, wing: false,
               paint: Color(red: 0.36, green: 0.52, blue: 0.5), glow: Neon.cyan,
               price: 0, repReq: 0, exhibition: 0, tapMult: 1, partBaseCost: 40),
        CarDef(id: "sedona", name: "Sedona Hauler", tagline: "Grocery getter with sleeper dreams.",
               tier: .daily, style: .wagon, wing: false,
               paint: Color(red: 0.55, green: 0.16, blue: 0.2), glow: Neon.amber,
               price: 2_500, repReq: 10, exhibition: 2, tapMult: 1.5, partBaseCost: 150),
        CarDef(id: "bantam", name: "Bantam Roadie", tagline: "Tiny roadster, giant grin.",
               tier: .street, style: .roadster, wing: false,
               paint: Color(red: 0.92, green: 0.14, blue: 0.2), glow: Neon.pink,
               price: 20_000, repReq: 40, exhibition: 10, tapMult: 2.5, partBaseCost: 800),
        CarDef(id: "vortex", name: "Vortex RZ", tagline: "Turbo coupe straight off a midnight touge run.",
               tier: .street, style: .coupe, wing: false,
               paint: Color(red: 0.12, green: 0.38, blue: 0.98), glow: Neon.cyan,
               price: 120_000, repReq: 120, exhibition: 40, tapMult: 4, partBaseCost: 3_500),
        CarDef(id: "kaido", name: "Kaido Driftline", tagline: "Zip-tied bumper, full-send angle.",
               tier: .drift, style: .coupe, wing: true,
               paint: Color(red: 0.56, green: 0.2, blue: 0.9), glow: Neon.pink,
               price: 900_000, repReq: 350, exhibition: 200, tapMult: 7, partBaseCost: 22_000),
        CarDef(id: "brutus", name: "Brutus 427", tagline: "Big-block thunder built for the quarter mile.",
               tier: .track, style: .muscle, wing: false,
               paint: Color(red: 0.95, green: 0.45, blue: 0.05), glow: Neon.amber,
               price: 8_000_000, repReq: 800, exhibition: 1_200, tapMult: 11, partBaseCost: 120_000),
        CarDef(id: "tsunami", name: "Tsunami Attack-R", tagline: "Time-attack aero monster. Lap records fear it.",
               tier: .track, style: .coupe, wing: true,
               paint: Color(red: 0.93, green: 0.93, blue: 0.96), glow: Neon.lime,
               price: 75_000_000, repReq: 2_000, exhibition: 8_000, tapMult: 18, partBaseCost: 900_000),
        CarDef(id: "veloce", name: "Veloce Stradale", tagline: "Mid-engine Italian-style drama.",
               tier: .supercar, style: .wedge, wing: false,
               paint: Color(red: 0.98, green: 0.82, blue: 0.1), glow: Neon.amber,
               price: 900_000_000, repReq: 5_000, exhibition: 70_000, tapMult: 32, partBaseCost: 9_000_000),
        CarDef(id: "aurelia", name: "Aurelia V12 Corsa", tagline: "Twelve cylinders screaming to 9,000 rpm.",
               tier: .supercar, style: .wedge, wing: true,
               paint: Color(red: 0.8, green: 0.05, blue: 0.12), glow: Neon.red,
               price: 15_000_000_000, repReq: 12_000, exhibition: 800_000, tapMult: 55, partBaseCost: 120_000_000),
        CarDef(id: "apex", name: "Apex Chimera XR", tagline: "1,800 hp of carbon-fibre legend.",
               tier: .hypercar, style: .hyper, wing: true,
               paint: Color(red: 0.08, green: 0.09, blue: 0.13), glow: Neon.pink,
               price: 400_000_000_000, repReq: 30_000, exhibition: 15_000_000, tapMult: 100,
               partBaseCost: 2_500_000_000),
    ]

    static func car(_ id: String) -> CarDef { cars.first { $0.id == id } ?? cars[0] }

    static let jobs: [JobDef] = [
        JobDef(id: "oil", name: "Oil Change", icon: "drop.fill", unlockLevel: 1,
               taps: 10, bonusMult: 8, xp: 5, rep: 1, steps: [
                   JobStep(name: "Drain the old oil", spot: p(0.74, 0.88)),
                   JobStep(name: "Swap the filter", spot: p(0.70, 0.62)),
                   JobStep(name: "Pour fresh oil", spot: p(0.83, 0.48)),
               ]),
        JobDef(id: "brakes", name: "Brake Pad Swap", icon: "circle.circle.fill", unlockLevel: 3,
               taps: 14, bonusMult: 18, xp: 9, rep: 3, steps: [
                   JobStep(name: "Front pads", spot: p(0.773, 0.76)),
                   JobStep(name: "Rear pads", spot: p(0.227, 0.76)),
                   JobStep(name: "Bleed the lines", spot: p(0.8, 0.5)),
               ]),
        JobDef(id: "tires", name: "Tire Rotation", icon: "arrow.triangle.2.circlepath", unlockLevel: 5,
               taps: 18, bonusMult: 32, xp: 14, rep: 5, steps: [
                   JobStep(name: "Rear wheels off", spot: p(0.227, 0.76)),
                   JobStep(name: "Front wheels off", spot: p(0.773, 0.76)),
                   JobStep(name: "Check alignment", spot: p(0.5, 0.9)),
               ]),
        JobDef(id: "coils", name: "Coilover Install", icon: "arrow.up.and.down", unlockLevel: 8,
               taps: 24, bonusMult: 60, xp: 24, rep: 9, steps: [
                   JobStep(name: "Jack it up", spot: p(0.5, 0.9)),
                   JobStep(name: "Front struts", spot: p(0.773, 0.58)),
                   JobStep(name: "Rear struts", spot: p(0.227, 0.58)),
                   JobStep(name: "Set ride height", spot: p(0.5, 0.7)),
               ]),
        JobDef(id: "turbo", name: "Turbo Kit Install", icon: "tornado", unlockLevel: 12,
               taps: 30, bonusMult: 110, xp: 40, rep: 15, steps: [
                   JobStep(name: "Strip the intake", spot: p(0.83, 0.5)),
                   JobStep(name: "Mount the turbo", spot: p(0.76, 0.58)),
                   JobStep(name: "Run intercooler piping", spot: p(0.93, 0.68)),
                   JobStep(name: "Fit the downpipe", spot: p(0.5, 0.88)),
               ]),
        JobDef(id: "engine", name: "Engine Rebuild", icon: "engine.combustion.fill", unlockLevel: 16,
               taps: 40, bonusMult: 220, xp: 70, rep: 26, steps: [
                   JobStep(name: "Pull the engine", spot: p(0.8, 0.48)),
                   JobStep(name: "Machine the block", spot: p(0.74, 0.62)),
                   JobStep(name: "Fit forged internals", spot: p(0.82, 0.56)),
                   JobStep(name: "Drop it back in", spot: p(0.8, 0.46)),
                   JobStep(name: "First start!", spot: p(0.06, 0.72)),
               ]),
    ]

    static func job(_ id: String) -> JobDef { jobs.first { $0.id == id } ?? jobs[0] }

    static let mechanics: [MechanicDef] = [
        MechanicDef(id: "apprentice", name: "Shop Apprentice", blurb: "Sweeps floors, finds your 10mm.",
                    icon: "person.fill", baseCost: 15, baseIncome: 0.1),
        MechanicDef(id: "toolcart", name: "Auto Tool Cart", blurb: "Self-driving cart that preps every job.",
                    icon: "cart.fill", baseCost: 100, baseIncome: 1),
        MechanicDef(id: "lube", name: "Lube Tech", blurb: "Oil changes on repeat, all day long.",
                    icon: "drop.fill", baseCost: 1_100, baseIncome: 8),
        MechanicDef(id: "tire", name: "Tire & Alignment Tech", blurb: "Mounts, balances, aligns.",
                    icon: "circle.circle.fill", baseCost: 12_000, baseIncome: 47),
        MechanicDef(id: "fab", name: "Fabricator", blurb: "TIG-welds cages and custom exhausts.",
                    icon: "flame.fill", baseCost: 130_000, baseIncome: 260),
        MechanicDef(id: "builder", name: "Engine Builder", blurb: "Blueprints forged short blocks.",
                    icon: "engine.combustion.fill", baseCost: 1_400_000, baseIncome: 1_400),
        MechanicDef(id: "tunerai", name: "AI Dyno Tuner", blurb: "Machine-learned maps, zero knock.",
                    icon: "cpu.fill", baseCost: 20_000_000, baseIncome: 7_800),
        MechanicDef(id: "raceeng", name: "Race Engineer", blurb: "Runs the whole race programme.",
                    icon: "flag.checkered", baseCost: 330_000_000, baseIncome: 44_000),
    ]

    static let mechanicGrowth = 1.15
    /// Owning this many of one crew type doubles that type's output.
    static let mechanicMilestones = [10, 25, 50, 100, 150, 200, 300, 400]

    static let equipment: [EquipmentDef] = [
        EquipmentDef(id: .airTools, name: "Air Tools", blurb: "Tap value ×2 per level",
                     icon: "bolt.fill", baseCost: 100, growth: 5, maxLevel: 12),
        EquipmentDef(id: .lift, name: "Vehicle Lift", blurb: "+25% crew income per level",
                     icon: "arrow.up.to.line", baseCost: 250, growth: 3.2, maxLevel: 12),
        EquipmentDef(id: .balancer, name: "Tire Balancer", blurb: "+30% job completion bonus per level",
                     icon: "circle.dashed", baseCost: 400, growth: 3.5, maxLevel: 10),
        EquipmentDef(id: .roof, name: "Roof & Neon Signage", blurb: "+50% reputation gain per level",
                     icon: "lightbulb.fill", baseCost: 300, growth: 4, maxLevel: 8),
        EquipmentDef(id: .scanner, name: "Diagnostic Scanner", blurb: "Each tap also earns +1% of income/sec per level",
                     icon: "waveform.path.ecg", baseCost: 5_000, growth: 7, maxLevel: 10),
        EquipmentDef(id: .dyno, name: "Dyno Tuner", blurb: "Unlocks dyno tuning. +15% boost strength per level",
                     icon: "gauge.with.dots.needle.67percent", baseCost: 5_000, growth: 8, maxLevel: 6),
        EquipmentDef(id: .lounge, name: "Crew Lounge", blurb: "+2h offline earnings cap per level",
                     icon: "cup.and.saucer.fill", baseCost: 2_000, growth: 5, maxLevel: 5),
        EquipmentDef(id: .salvage, name: "Salvage Scanner", blurb: "+25% chance of rarer crate finds per level",
                     icon: "magnifyingglass", baseCost: 3_000, growth: 5, maxLevel: 5),
    ]

    static func equip(_ id: EquipID) -> EquipmentDef { equipment.first { $0.id == id }! }

    static let yards: [YardDef] = [
        YardDef(id: "pick", name: "Pick-n-Pull", blurb: "Local yard. Mostly junk, sometimes gold.",
                unlockLevel: 1, duration: 60, baseFee: 50, feeSeconds: 15,
                odds: [0.78, 0.18, 0.04, 0.0]),
        YardDef(id: "import", name: "Import Salvage Co.", blurb: "Container-fresh half-cuts from overseas.",
                unlockLevel: 5, duration: 240, baseFee: 2_500, feeSeconds: 45,
                odds: [0.48, 0.35, 0.14, 0.03]),
        YardDef(id: "vintage", name: "Vintage Boneyard", blurb: "Barn finds and unobtainium panels.",
                unlockLevel: 10, duration: 720, baseFee: 60_000, feeSeconds: 120,
                odds: [0.20, 0.40, 0.30, 0.10]),
    ]

    static func yard(_ id: String) -> YardDef { yards.first { $0.id == id } ?? yards[0] }

    static let events: [EventDef] = [
        EventDef(id: "coffee", name: "Cars & Coffee",
                 blurb: "Weekend meet. Keep the crowd hyped — but not rowdy enough to draw the cops.",
                 icon: "cup.and.saucer.fill", kind: .hype, color: Neon.amber,
                 repReq: 50, cooldown: 300, minCash: 2_000, incomeSeconds: 180, tapEquivalent: 150,
                 rep: 40, maxCrates: 2, crateYard: "pick"),
        EventDef(id: "drags", name: "Street Drag Tournament",
                 blurb: "Three rivals, one strip. Launch on green — jump the light and you're out.",
                 icon: "flag.checkered", kind: .drag, color: Neon.pink,
                 repReq: 500, cooldown: 600, minCash: 50_000, incomeSeconds: 400, tapEquivalent: 400,
                 rep: 150, maxCrates: 3, crateYard: "import"),
        EventDef(id: "mega", name: "Midnight Mega Meet",
                 blurb: "The whole city shows up. Biggest crowd, biggest payout.",
                 icon: "moon.stars.fill", kind: .hype, color: Neon.purple,
                 repReq: 3_000, cooldown: 900, minCash: 2_000_000, incomeSeconds: 900, tapEquivalent: 1_000,
                 rep: 600, maxCrates: 3, crateYard: "vintage"),
    ]
}
