import Foundation

// Arrays preserve screenplay, breakdown and shooting order. IDs never depend on labels.
struct Film: Codable, Equatable, Identifiable {
    let id: UUID
    var title: String
    var scenes: [FilmScene]
    var screenplay: Screenplay?
    var props: [Prop] = []
    var locations: [Location] = []
    var casting: [CastingEntry] = []
    var documents: [FilmDocument] = []
    var files: [FilmFile] = []

    static func initial() -> Film {
        Film(id: UUID(), title: "DATURA", scenes: FilmScene.datura)
    }

    func scenes(linkedTo reference: BreakdownValue) -> [FilmScene] {
        scenes.filter { scene in
            scene.categories.contains { $0.items.contains { $0.value == reference } }
        }
    }

    mutating func deleteResource(_ reference: BreakdownValue, confirmed: Bool = false) throws {
        if !confirmed && !scenes(linkedTo: reference).isEmpty { throw FilmError.confirmation }
        switch reference {
        case .prop(let id): props.removeAll { $0.id == id }
        case .location(let id): locations.removeAll { $0.id == id }
        case .text: throw FilmError.invalidLink
        }
        for i in scenes.indices {
            for j in scenes[i].categories.indices {
                scenes[i].categories[j].items.removeAll { $0.value == reference }
            }
        }
    }
}

struct Screenplay: Codable, Equatable, Identifiable {
    var id = UUID()
    var filename: String
    var fileID: UUID
    var paragraphs: [Paragraph]

    struct Paragraph: Codable, Equatable, Identifiable {
        var id = UUID()
        var style: String
        var text: String
    }
}

struct BreakdownCategory: Codable, Equatable, Identifiable {
    enum Kind: String, Codable { case plain, props, locations }
    var id = UUID()
    var label: String
    var kind: Kind
    var items: [BreakdownItem] = []
}

struct BreakdownItem: Codable, Equatable, Identifiable {
    var id = UUID()
    var value: BreakdownValue
}

enum BreakdownValue: Codable, Hashable {
    case text(String)
    case prop(UUID)
    case location(UUID)
}

struct Shot: Codable, Equatable, Identifiable {
    enum Status: String, Codable { case open, complete, reshoot }
    var id = UUID()
    var number: String
    var description = ""
    var status = Status.open
    private(set) var nextTakeNumber = 1
    var takes: [Take] = []

    @discardableResult
    mutating func logTake(id: UUID = UUID(), favourite: Bool = false, notes: String = "", filename: String = "") -> UUID {
        let take = Take(id: id, number: nextTakeNumber, favourite: favourite, notes: notes, filename: filename)
        nextTakeNumber += 1
        takes.append(take)
        return take.id
    }
}

struct Take: Codable, Equatable, Identifiable {
    var id = UUID()
    let number: Int
    var favourite = false
    var notes = ""
    var filename = ""
}

extension FilmScene {
    var favouriteGroups: [(shot: Shot, takes: [Take])] {
        shots.compactMap { shot in
            let favourites = shot.takes.filter(\.favourite)
            return favourites.isEmpty ? nil : (shot, favourites)
        }
    }

    var remainingShots: [Shot] { shots.filter { $0.status != .complete } }

    var suggestedShotNumber: String {
        let used = Set(shots.map { $0.number.uppercased() })
        var index = 0
        while true {
            var n = index
            var suffix = ""
            repeat {
                suffix = String(UnicodeScalar(65 + n % 26)!) + suffix
                n = n / 26 - 1
            } while n >= 0
            let label = number + suffix
            if !used.contains(label.uppercased()) { return label }
            index += 1
        }
    }

    @discardableResult
    mutating func addShot(number: String? = nil, description: String = "") throws -> UUID {
        let label = (number ?? suggestedShotNumber).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !label.isEmpty, !shots.contains(where: { $0.number.uppercased() == label.uppercased() })
        else { throw FilmError.shotNumber }
        let shot = Shot(number: label, description: description)
        shots.append(shot)
        return shot.id
    }

    mutating func deleteShot(id: UUID, confirmed: Bool = false) throws {
        if !confirmed && shots.contains(where: { $0.id == id && !$0.takes.isEmpty }) {
            throw FilmError.confirmation
        }
        shots.removeAll { $0.id == id }
    }
}

struct Prop: Codable, Equatable, Identifiable {
    enum Status: String, Codable { case pending, arranged, acquired }
    var id = UUID()
    var name: String
    var quantity: Int?
    var status = Status.pending
    var notes = ""
}

struct Location: Codable, Equatable, Identifiable {
    enum Status: String, Codable { case pending, shortlisted, confirmed }
    var id = UUID()
    var name: String
    var address = ""
    var mapLink = ""
    var status = Status.pending
    var notes = ""
    var photoIDs: [UUID] = []
}

struct CastingEntry: Codable, Equatable, Identifiable {
    var id = UUID()
    var character: String
    var requirement = ""
    var person = ""
}

struct FilmDocument: Codable, Equatable, Identifiable {
    var id = UUID()
    var name: String
    var fileID: UUID
}

struct FilmFile: Codable, Hashable, Identifiable {
    enum Kind: String, Codable { case screenplay, pdf, photo }
    let id: UUID
    let kind: Kind
    let size: Int
    let sha256: String
}

enum FilmError: LocalizedError {
    case invalidLink, duplicateID, shotNumber, takeNumber, confirmation, invalidFile, unsupported, damaged, stale

    var errorDescription: String? {
        switch self {
        case .invalidLink: "A link is missing, repeated or points to the wrong kind of item."
        case .duplicateID: "Two film records have the same ID."
        case .shotNumber: "Use a unique shot number within this scene."
        case .takeNumber: "The take numbers are invalid."
        case .confirmation: "Confirm deletion of this item and its linked work."
        case .invalidFile: "A required file is missing or damaged."
        case .unsupported: "This version of Slate cannot read this film format."
        case .damaged: "Slate could not verify this film’s data."
        case .stale: "The film changed since this copy was opened. Reopen Slate before replacing it."
        }
    }
}

extension Film {
    func validate() throws {
        var ids: Set<UUID> = [id]
        func claim(_ id: UUID) throws {
            guard ids.insert(id).inserted else { throw FilmError.duplicateID }
        }
        var kinds: [UUID: FilmFile.Kind] = [:]
        for file in files {
            try claim(file.id)
            guard file.size >= 0, file.sha256.utf8.count == 64,
                  file.sha256.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) })
            else { throw FilmError.invalidFile }
            kinds[file.id] = file.kind
        }
        var anchors = Set<UUID>()
        if let script = screenplay {
            try claim(script.id)
            guard kinds[script.fileID] == .screenplay else { throw FilmError.invalidLink }
            for paragraph in script.paragraphs {
                try claim(paragraph.id)
                if paragraph.style == "Scene Heading" { anchors.insert(paragraph.id) }
            }
        }
        for doc in documents {
            try claim(doc.id)
            guard kinds[doc.fileID] == .pdf else { throw FilmError.invalidLink }
        }
        for location in locations {
            try claim(location.id)
            guard location.photoIDs.allSatisfy({ kinds[$0] == .photo }) else { throw FilmError.invalidLink }
        }
        for person in casting { try claim(person.id) }
        for prop in props { try claim(prop.id) }
        let propIDs = Set(props.map(\.id))
        let locationIDs = Set(locations.map(\.id))
        for scene in scenes {
            try claim(scene.id)
            if let anchor = scene.anchor, anchors.remove(anchor) == nil { throw FilmError.invalidLink }
            var links = Set<BreakdownValue>()
            for category in scene.categories {
                try claim(category.id)
                for item in category.items {
                    try claim(item.id)
                    switch (category.kind, item.value) {
                    case (.plain, .text): continue
                    case (.props, .prop(let id)) where propIDs.contains(id): break
                    case (.locations, .location(let id)) where locationIDs.contains(id): break
                    default: throw FilmError.invalidLink
                    }
                    guard links.insert(item.value).inserted else { throw FilmError.invalidLink }
                }
            }
            var numbers = Set<String>()
            for shot in scene.shots {
                try claim(shot.id)
                let label = shot.number.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                guard !label.isEmpty, numbers.insert(label).inserted else { throw FilmError.shotNumber }
                var last = 0
                for take in shot.takes {
                    try claim(take.id)
                    guard take.number > last else { throw FilmError.takeNumber }
                    last = take.number
                }
                guard shot.nextTakeNumber > last, shot.nextTakeNumber < Int.max else { throw FilmError.takeNumber }
            }
        }
    }
}
