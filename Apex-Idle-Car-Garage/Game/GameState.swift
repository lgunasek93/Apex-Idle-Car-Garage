import SwiftUI
import Observation

// MARK: - Small value types

struct Crate: Codable, Identifiable, Equatable {
    var id = UUID()
    var yardID: String
}

struct RunnerTrip: Codable, Identifiable {
    var id = UUID()
    var yardID: String
    var start: Date
    var end: Date
}

struct OfflineReport {
    let seconds: Double
    let cash: Double
    let capped: Bool
}

struct CrateReward {
    let rarity: Rarity
    let part: PartCategory
    let cash: Double
    let yardName: String
}

struct EventReward {
    let performance: Double
    let cash: Double
    let rep: Double
    let crates: Int
}

struct Toast: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let icon: String
    let color: Color
}

struct TapResult {
    let cash: Double
    let completed: Bool
    let bonus: Double
}

enum BuyQty: Int, CaseIterable {
    case one, ten, max
    var label: String { ["×1", "×10", "MAX"][rawValue] }
}

enum TuneHit { case perfect, good, miss }

enum EventStatus {
    case locked
    case cooldown(Double)
    case ready
}

// MARK: - Game state

@Observable
final class GameState {
    static let maxPartLevel = 10
    private static let saveKey = "apex.save.v1"

    // Persistent
    var cash: Double = 0
    /// Earned since the last relocation (drives fame gain).
    var runEarnings: Double = 0
    var totalEarnings: Double = 0
    var xp: Double = 0
    var level = 1
    var rep: Double = 0
    var fame = 0
    var mechanics: [String: Int] = [:]
    var equipment: [String: Int] = [:]
    /// carID -> part category -> level
    var ownedCars: [String: [String: Int]] = ["mako": [:]]
    var activeCarID = "mako"
    var selectedJobID = "oil"
    var jobProgress: Double = 0
    /// "category|rarity" -> count
    var salvage: [String: Int] = [:]
    var crates: [Crate] = []
    var trips: [RunnerTrip] = []
    var runnerSlots = 1
    var eventCooldowns: [String: Date] = [:]
    var dynoBoostMult: Double = 1
    var dynoBoostEnd = Date.distantPast
    var dynoCooldownEnd = Date.distantPast
    var lastSeen = Date()
    var totalTaps = 0
    var jobsDone = 0
    var hapticsOn = true

    // Transient
    var now = Date()
    var toasts: [Toast] = []
    var offlineReport: OfflineReport?
    var crateReveal: CrateReward?
    var activeEvent: EventDef?
    private var lastTick = Date()
    private var lastSave = Date()

    init() {
        load()
        handleReturn()
    }

    // MARK: Money

    func earn(_ amount: Double) {
        guard amount > 0 else { return }
        cash += amount
        runEarnings += amount
        totalEarnings += amount
    }

    private func spend(_ amount: Double) -> Bool {
        guard cash >= amount else { return false }
        cash -= amount
        return true
    }

    // MARK: Multipliers

    func equipLevel(_ id: EquipID) -> Int { equipment[id.rawValue] ?? 0 }

    var fameMult: Double { 1 + 0.1 * Double(fame) }

    var collectionMult: Double {
        1 + ownedCars.keys.reduce(0) { $0 + GameData.car($1).tier.collectionBonus }
    }

    var dynoActive: Bool { dynoBoostMult > 1 && now < dynoBoostEnd }

    /// All permanent multipliers (no dyno boost).
    var globalBase: Double { fameMult * collectionMult }
    var globalMult: Double { globalBase * (dynoActive ? dynoBoostMult : 1) }
    var repMult: Double { 1 + 0.5 * Double(equipLevel(.roof)) }
    var offlineCap: Double { 7200 * Double(1 + equipLevel(.lounge)) }

    // MARK: Crew

    func mechCount(_ m: MechanicDef) -> Int { mechanics[m.id] ?? 0 }

    func milestoneMult(_ count: Int) -> Double {
        pow(2, Double(GameData.mechanicMilestones.filter { count >= $0 }.count))
    }

    func nextMilestone(_ count: Int) -> Int? {
        GameData.mechanicMilestones.first { $0 > count }
    }

    /// Income per second of a single unit, with every multiplier applied.
    func mechUnitIncome(_ m: MechanicDef) -> Double {
        m.baseIncome * milestoneMult(mechCount(m)) * liftMult * globalMult
    }

    var liftMult: Double { 1 + 0.25 * Double(equipLevel(.lift)) }

    private var crewRaw: Double {
        GameData.mechanics.reduce(0) { sum, m in
            let n = mechCount(m)
            return sum + m.baseIncome * Double(n) * milestoneMult(n)
        }
    }

    var crewTotal: Int { mechanics.values.reduce(0, +) }

    func mechCost(_ m: MechanicDef, qty: Int) -> Double {
        let g = GameData.mechanicGrowth
        let first = m.baseCost * pow(g, Double(mechCount(m)))
        return first * (pow(g, Double(qty)) - 1) / (g - 1)
    }

    func maxAffordable(_ m: MechanicDef) -> Int {
        let g = GameData.mechanicGrowth
        let first = m.baseCost * pow(g, Double(mechCount(m)))
        guard cash >= first else { return 0 }
        return Int(floor(log(cash * (g - 1) / first + 1) / log(g)))
    }

    func resolvedQty(_ m: MechanicDef, _ mode: BuyQty) -> Int {
        switch mode {
        case .one: 1
        case .ten: 10
        case .max: max(1, maxAffordable(m))
        }
    }

    func buyMechanic(_ m: MechanicDef, qty: Int) {
        guard qty > 0, spend(mechCost(m, qty: qty)) else { return }
        mechanics[m.id, default: 0] += qty
    }

    // MARK: Equipment

    func equipCost(_ e: EquipmentDef) -> Double {
        e.baseCost * pow(e.growth, Double(equipLevel(e.id)))
    }

    func buyEquipment(_ e: EquipmentDef) {
        guard equipLevel(e.id) < e.maxLevel, spend(equipCost(e)) else { return }
        equipment[e.id.rawValue, default: 0] += 1
    }

    // MARK: Cars & parts

    var activeCar: CarDef { GameData.car(activeCarID) }

    func owns(_ car: CarDef) -> Bool { ownedCars[car.id] != nil }

    func partLevel(_ carID: String, _ cat: PartCategory) -> Int {
        ownedCars[carID]?[cat.rawValue] ?? 0
    }

    func totalPartLevels(_ carID: String) -> Int {
        ownedCars[carID]?.values.reduce(0, +) ?? 0
    }

    func partCost(_ car: CarDef, _ cat: PartCategory) -> Double {
        car.partBaseCost * cat.costFactor * pow(1.8, Double(partLevel(car.id, cat)))
    }

    func buyPart(_ cat: PartCategory) {
        let car = activeCar
        guard partLevel(car.id, cat) < Self.maxPartLevel, spend(partCost(car, cat)) else { return }
        ownedCars[car.id, default: [:]][cat.rawValue, default: 0] += 1
    }

    private func salvageKey(_ cat: PartCategory, _ rarity: Rarity) -> String {
        "\(cat.rawValue)|\(rarity.rawValue)"
    }

    func salvageCount(_ cat: PartCategory, _ rarity: Rarity) -> Int {
        salvage[salvageKey(cat, rarity)] ?? 0
    }

    func bestSalvage(_ cat: PartCategory) -> Rarity? {
        Rarity.allCases.reversed().first { salvageCount(cat, $0) > 0 }
    }

    var salvageTotal: Int { salvage.values.reduce(0, +) }

    /// Fit the best salvaged part for this category onto the car in the bay — free levels.
    func installSalvage(_ cat: PartCategory) {
        let car = activeCar
        let current = partLevel(car.id, cat)
        guard current < Self.maxPartLevel, let rarity = bestSalvage(cat) else { return }
        let key = salvageKey(cat, rarity)
        salvage[key, default: 1] -= 1
        if salvage[key] ?? 0 <= 0 { salvage[key] = nil }
        ownedCars[car.id, default: [:]][cat.rawValue] = min(Self.maxPartLevel, current + rarity.levels)
        toast("Fitted \(rarity.name) \(cat.salvageName)", icon: "wrench.and.screwdriver.fill", color: rarity.color)
    }

    func carExhibitionRaw(_ car: CarDef) -> Double {
        car.exhibition * (1 + 0.1 * Double(totalPartLevels(car.id)))
    }

    func carExhibition(_ car: CarDef) -> Double { carExhibitionRaw(car) * globalMult }

    func carPartBonus(_ carID: String) -> Double { 1 + 0.15 * Double(totalPartLevels(carID)) }

    func carValue(_ car: CarDef) -> Double {
        max(car.price, car.partBaseCost * 12) * (1 + 0.08 * Double(totalPartLevels(car.id)))
    }

    func carBeatUp(_ car: CarDef) -> Bool {
        car.id == "mako" && partLevel(car.id, .bodyKit) == 0
    }

    func carHasWing(_ car: CarDef) -> Bool {
        car.wing || partLevel(car.id, .bodyKit) >= 5
    }

    func canBuy(_ car: CarDef) -> Bool {
        !owns(car) && cash >= car.price && rep >= car.repReq
    }

    func buyCar(_ car: CarDef) {
        guard canBuy(car), spend(car.price) else { return }
        ownedCars[car.id] = [:]
        toast("\(car.name) joins the showroom!", icon: "car.fill", color: car.tier.color)
    }

    func setActiveCar(_ car: CarDef) {
        guard owns(car) else { return }
        activeCarID = car.id
    }

    private var exhibitionRaw: Double {
        ownedCars.keys.reduce(0) { $0 + carExhibitionRaw(GameData.car($1)) }
    }

    var exhibitionIncome: Double { exhibitionRaw * globalMult }

    var repPerSec: Double {
        ownedCars.keys.reduce(0) { $0 + GameData.car($1).tier.repPerSec } * repMult
    }

    // MARK: Income

    var passiveBase: Double { (crewRaw * liftMult + exhibitionRaw) * globalBase }
    var passiveIncome: Double { passiveBase * (dynoActive ? dynoBoostMult : 1) }

    var tapValue: Double {
        let car = activeCar
        let base = pow(2, Double(equipLevel(.airTools)))
            * (1 + 0.05 * Double(level - 1))
            * car.tapMult
            * carPartBonus(car.id)
        return base * globalMult + passiveIncome * 0.01 * Double(equipLevel(.scanner))
    }

    // MARK: Jobs

    var job: JobDef { GameData.job(selectedJobID) }

    var jobBonus: Double {
        tapValue * job.bonusMult * (1 + 0.3 * Double(equipLevel(.balancer)))
    }

    var jobStepIndex: Int {
        let j = job
        let perStep = Double(j.taps) / Double(j.steps.count)
        return min(j.steps.count - 1, Int(jobProgress / perStep))
    }

    func selectJob(_ j: JobDef) {
        guard level >= j.unlockLevel, j.id != selectedJobID else { return }
        selectedJobID = j.id
        jobProgress = 0
    }

    @discardableResult
    func tap(precise: Bool) -> TapResult {
        let mult = precise ? 2.0 : 1.0
        let earned = tapValue * mult
        earn(earned)
        totalTaps += 1
        jobProgress += mult

        let j = job
        guard jobProgress >= Double(j.taps) else {
            return TapResult(cash: earned, completed: false, bonus: 0)
        }
        let bonus = jobBonus
        earn(bonus)
        rep += j.rep * repMult
        jobProgress = 0
        jobsDone += 1
        addXP(j.xp)
        return TapResult(cash: earned, completed: true, bonus: bonus)
    }

    // MARK: XP

    var xpNeeded: Double { (30 * pow(1.35, Double(level - 1))).rounded() }

    func addXP(_ amount: Double) {
        xp += amount
        while xp >= xpNeeded {
            xp -= xpNeeded
            level += 1
            toast("Level \(level)!", icon: "arrow.up.circle.fill", color: Neon.cyan)
            if let j = GameData.jobs.first(where: { $0.unlockLevel == level }) {
                selectedJobID = j.id
                jobProgress = 0
                toast("New job: \(j.name)", icon: j.icon, color: Neon.lime)
            }
            if let y = GameData.yards.first(where: { $0.unlockLevel == level }), level > 1 {
                toast("New yard: \(y.name)", icon: "shippingbox.fill", color: Neon.amber)
            }
        }
    }

    // MARK: Scrap yard

    func yardFee(_ y: YardDef) -> Double { max(y.baseFee, (passiveBase * y.feeSeconds).rounded()) }

    var freeRunners: Int { max(0, runnerSlots - trips.count) }

    var runnerSlotCost: Double? {
        switch runnerSlots {
        case 1: 2_500
        case 2: 250_000
        default: nil
        }
    }

    func buyRunnerSlot() {
        guard let cost = runnerSlotCost, spend(cost) else { return }
        runnerSlots += 1
    }

    func canSend(_ y: YardDef) -> Bool {
        level >= y.unlockLevel && freeRunners > 0 && cash >= yardFee(y)
    }

    func sendRunner(_ y: YardDef) {
        guard canSend(y), spend(yardFee(y)) else { return }
        let start = Date()
        trips.append(RunnerTrip(yardID: y.id, start: start, end: start.addingTimeInterval(y.duration)))
    }

    /// Crate odds for a yard after the Salvage Scanner bonus.
    func yardOdds(_ y: YardDef) -> [Double] {
        let luck = 1 + 0.25 * Double(equipLevel(.salvage))
        let weights = y.odds.enumerated().map { $0.offset == 0 ? $0.element : $0.element * luck }
        let total = weights.reduce(0, +)
        return weights.map { $0 / total }
    }

    func openCrate(_ crate: Crate) {
        guard let idx = crates.firstIndex(of: crate) else { return }
        crates.remove(at: idx)
        let yard = GameData.yard(crate.yardID)
        let odds = yardOdds(yard)
        var roll = Double.random(in: 0..<1)
        var rarity = Rarity.common
        for (i, chance) in odds.enumerated() {
            if roll < chance {
                rarity = Rarity(rawValue: i) ?? .common
                break
            }
            roll -= chance
        }
        let part = PartCategory.allCases.randomElement() ?? .intake
        let scrapCash = yardFee(yard) * rarity.scrapFactor
        salvage[salvageKey(part, rarity), default: 0] += 1
        earn(scrapCash)
        addXP((xpNeeded * 0.04).rounded(.up))
        crateReveal = CrateReward(rarity: rarity, part: part, cash: scrapCash, yardName: yard.name)
    }

    // MARK: Events

    func eventStatus(_ e: EventDef) -> EventStatus {
        if rep < e.repReq { return .locked }
        if let until = eventCooldowns[e.id], until > now {
            return .cooldown(until.timeIntervalSince(now))
        }
        return .ready
    }

    var anyEventReady: Bool {
        GameData.events.contains { if case .ready = eventStatus($0) { true } else { false } }
    }

    func startEvent(_ e: EventDef) {
        guard case .ready = eventStatus(e) else { return }
        activeEvent = e
    }

    func finishEvent(_ e: EventDef, performance: Double) -> EventReward {
        let p = min(1, max(0, performance))
        let base = max(e.minCash, passiveBase * e.incomeSeconds + tapValue * e.tapEquivalent)
        let cashGain = base * (0.25 + 1.25 * p)
        let repGain = e.rep * repMult * (0.3 + 0.7 * p)
        let crateCount: Int
        if p >= 0.8 { crateCount = e.maxCrates }
        else if p >= 0.45 { crateCount = max(1, e.maxCrates - 1) }
        else if p >= 0.2 { crateCount = 1 }
        else { crateCount = 0 }

        earn(cashGain)
        rep += repGain
        for _ in 0..<crateCount { crates.append(Crate(yardID: e.crateYard)) }
        addXP((xpNeeded * 0.25 * (0.4 + 0.6 * p)).rounded(.up))
        eventCooldowns[e.id] = Date().addingTimeInterval(e.cooldown)
        save()
        return EventReward(performance: p, cash: cashGain, rep: repGain, crates: crateCount)
    }

    // MARK: Dyno

    var dynoUnlocked: Bool { equipLevel(.dyno) > 0 }
    var dynoReady: Bool { dynoUnlocked && now >= dynoCooldownEnd }

    func applyTune(_ hits: [TuneHit]) -> (mult: Double, duration: Double) {
        let lvl = Double(max(1, equipLevel(.dyno)))
        var bonus = 0.0
        for hit in hits {
            switch hit {
            case .perfect: bonus += 0.75
            case .good: bonus += 0.4
            case .miss: bonus += 0.1
            }
        }
        let mult = 1 + bonus * (1 + 0.15 * (lvl - 1))
        let duration = 150 + 30 * lvl
        let t = Date()
        dynoBoostMult = mult
        dynoBoostEnd = t.addingTimeInterval(duration)
        dynoCooldownEnd = t.addingTimeInterval(60)
        now = t
        addXP((xpNeeded * 0.08).rounded(.up))
        return (mult, duration)
    }

    // MARK: Prestige (relocate)

    var fameGain: Int { Int(floor(sqrt(runEarnings / 1_000_000))) }

    func relocate() {
        let gain = fameGain
        guard gain > 0 else { return }
        fame += gain
        cash = 0
        runEarnings = 0
        xp = 0
        level = 1
        rep = 0
        mechanics = [:]
        equipment = [:]
        ownedCars = ["mako": [:]]
        activeCarID = "mako"
        selectedJobID = "oil"
        jobProgress = 0
        trips = []
        eventCooldowns = [:]
        dynoBoostMult = 1
        dynoBoostEnd = .distantPast
        dynoCooldownEnd = .distantPast
        save()
        toast("New location! +\(gain) fame", icon: "crown.fill", color: Neon.pink)
    }

    // MARK: Toasts

    func toast(_ text: String, icon: String, color: Color) {
        let item = Toast(text: text, icon: icon, color: color)
        toasts.append(item)
        if toasts.count > 4 { toasts.removeFirst(toasts.count - 4) }
        Task {
            try? await Task.sleep(for: .seconds(2.6))
            toasts.removeAll { $0.id == item.id }
        }
    }

    // MARK: Time

    /// Called ~10×/sec while the app is in the foreground.
    func tick() {
        let t = Date()
        let dt = t.timeIntervalSince(lastTick)
        if dt > 5 {
            handleReturn()
            return
        }
        lastTick = t
        now = t
        lastSeen = t
        if dt > 0 {
            earn(passiveIncome * dt)
            rep += repPerSec * dt
        }

        let finished = trips.filter { $0.end <= t }
        if !finished.isEmpty {
            trips.removeAll { $0.end <= t }
            for trip in finished { crates.append(Crate(yardID: trip.yardID)) }
            let label = finished.count == 1 ? "a crate" : "\(finished.count) crates"
            toast("Runner's back with \(label)!", icon: "shippingbox.fill", color: Neon.amber)
        }

        if dynoBoostMult > 1, t >= dynoBoostEnd {
            dynoBoostMult = 1
            toast("Dyno boost wore off", icon: "bolt.slash.fill", color: Neon.dim)
        }

        if t.timeIntervalSince(lastSave) > 5 { save() }
    }

    /// Grants earnings for time spent away (app closed or backgrounded).
    func handleReturn() {
        let t = Date()
        let elapsed = max(0, t.timeIntervalSince(lastSeen))
        lastTick = t
        now = t
        lastSeen = t
        guard elapsed > 5 else { return }
        let cap = offlineCap
        let secs = min(elapsed, cap)
        let gain = passiveBase * secs
        earn(gain)
        rep += repPerSec * secs
        if elapsed > 60, gain > 0 {
            offlineReport = OfflineReport(seconds: elapsed, cash: gain, capped: elapsed > cap)
        }
    }

    // MARK: Persistence

    private struct Snapshot: Codable {
        var cash: Double
        var runEarnings: Double
        var totalEarnings: Double
        var xp: Double
        var level: Int
        var rep: Double
        var fame: Int
        var mechanics: [String: Int]
        var equipment: [String: Int]
        var ownedCars: [String: [String: Int]]
        var activeCarID: String
        var selectedJobID: String
        var jobProgress: Double
        var salvage: [String: Int]
        var crates: [Crate]
        var trips: [RunnerTrip]
        var runnerSlots: Int
        var eventCooldowns: [String: Date]
        var dynoBoostMult: Double
        var dynoBoostEnd: Date
        var dynoCooldownEnd: Date
        var lastSeen: Date
        var totalTaps: Int
        var jobsDone: Int
        var hapticsOn: Bool
    }

    func save() {
        lastSave = Date()
        let snap = Snapshot(
            cash: cash, runEarnings: runEarnings, totalEarnings: totalEarnings, xp: xp, level: level,
            rep: rep, fame: fame, mechanics: mechanics, equipment: equipment, ownedCars: ownedCars,
            activeCarID: activeCarID, selectedJobID: selectedJobID, jobProgress: jobProgress,
            salvage: salvage, crates: crates, trips: trips, runnerSlots: runnerSlots,
            eventCooldowns: eventCooldowns, dynoBoostMult: dynoBoostMult, dynoBoostEnd: dynoBoostEnd,
            dynoCooldownEnd: dynoCooldownEnd, lastSeen: lastSeen, totalTaps: totalTaps,
            jobsDone: jobsDone, hapticsOn: hapticsOn
        )
        if let data = try? JSONEncoder().encode(snap) {
            UserDefaults.standard.set(data, forKey: Self.saveKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: Self.saveKey),
              let s = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        cash = s.cash
        runEarnings = s.runEarnings
        totalEarnings = s.totalEarnings
        xp = s.xp
        level = max(1, s.level)
        rep = s.rep
        fame = s.fame
        mechanics = s.mechanics
        equipment = s.equipment
        ownedCars = s.ownedCars.isEmpty ? ["mako": [:]] : s.ownedCars
        activeCarID = ownedCars[s.activeCarID] != nil ? s.activeCarID : "mako"
        selectedJobID = s.selectedJobID
        jobProgress = s.jobProgress
        salvage = s.salvage
        crates = s.crates
        trips = s.trips
        runnerSlots = max(1, s.runnerSlots)
        eventCooldowns = s.eventCooldowns
        dynoBoostMult = s.dynoBoostMult
        dynoBoostEnd = s.dynoBoostEnd
        dynoCooldownEnd = s.dynoCooldownEnd
        lastSeen = s.lastSeen
        totalTaps = s.totalTaps
        jobsDone = s.jobsDone
        hapticsOn = s.hapticsOn
    }

    /// Wipes everything, including fame. Used by the "Erase save" button.
    func hardReset() {
        UserDefaults.standard.removeObject(forKey: Self.saveKey)
        cash = 0
        runEarnings = 0
        totalEarnings = 0
        xp = 0
        level = 1
        rep = 0
        fame = 0
        mechanics = [:]
        equipment = [:]
        ownedCars = ["mako": [:]]
        activeCarID = "mako"
        selectedJobID = "oil"
        jobProgress = 0
        salvage = [:]
        crates = []
        trips = []
        runnerSlots = 1
        eventCooldowns = [:]
        dynoBoostMult = 1
        dynoBoostEnd = .distantPast
        dynoCooldownEnd = .distantPast
        totalTaps = 0
        jobsDone = 0
        lastSeen = Date()
        save()
    }

    #if DEBUG
    /// Developer shortcuts for testing later-game screens (Debug builds only).
    func debugGrant(cash amount: Double = 0, rep repAmount: Double = 0, levels: Int = 0) {
        earn(amount)
        rep += repAmount
        for _ in 0..<levels { addXP(xpNeeded - xp) }
    }

    func debugSkipTimers() {
        let past = Date().addingTimeInterval(-1)
        trips = trips.map { RunnerTrip(id: $0.id, yardID: $0.yardID, start: $0.start, end: past) }
        eventCooldowns = [:]
        dynoCooldownEnd = past
    }
    #endif
}
