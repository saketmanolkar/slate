import Foundation

struct ScriptBlock: Identifiable {
    let heading: Draft.Paragraph
    let body: [Draft.Paragraph]
    var id: UUID { heading.id }

    static func split(_ paragraphs: [Draft.Paragraph]) -> [Self] {
        let starts = paragraphs.indices.filter { paragraphs[$0].style == "Scene Heading" }
        return zip(starts, starts.dropFirst() + [paragraphs.count]).map { start, end in
            Self(heading: paragraphs[start], body: Array(paragraphs[(start+1)..<end]))
        }
    }

    static func key(_ text: String) -> String {
        text.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).joined(separator: " ")
    }

    var setting: String {
        heading.text.replacingOccurrences(of: #"\s+[–—-]\s+"#, with: " · ", options: .regularExpression)
    }

    var fingerprint: [String] {
        [heading.text] + body.flatMap { [$0.style, $0.text] }
    }

    var excerpt: String {
        String(body.prefix(3).map(\.text).joined(separator: " ").prefix(180))
    }
}

struct Revision: Identifiable {
    enum Match: Hashable {
        case review, new, existing(UUID)
    }

    let id = UUID()
    let generation: Int
    let original: Film
    let draft: Draft
    let blocks: [ScriptBlock]
    let prior: [UUID: ScriptBlock]
    var choices: [Match]

    init(film: Film, draft: Draft, generation: Int) throws {
        self.draft = draft
        self.generation = generation
        self.original = film
        let incoming = ScriptBlock.split(draft.paragraphs)
        guard !incoming.isEmpty, incoming.count <= 1000 else { throw DraftError.xml }
        blocks = incoming
        let old = ScriptBlock.split(film.screenplay?.paragraphs ?? [])
        let lookup = Dictionary(uniqueKeysWithValues: old.map { ($0.id, $0) })
        var previous = [UUID: ScriptBlock]()
        for scene in film.scenes {
            if let anchor = scene.anchor, let block = lookup[anchor] { previous[scene.id] = block }
        }
        prior = previous
        // Only unique matches of both heading and the entire non-empty body are preselected.
        let oldGroups = Dictionary(grouping: previous.keys, by: { previous[$0]?.fingerprint ?? [] })
        let counts = Dictionary(grouping: incoming, by: \.fingerprint)
        choices = incoming.map { block in
            guard block.body.contains(where: { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }),
                  counts[block.fingerprint]?.count == 1,
                  let candidates = oldGroups[block.fingerprint], candidates.count == 1,
                  let candidate = candidates.first else { return .review }
            return .existing(candidate)
        }
    }

    var selected: [UUID] {
        choices.compactMap { if case .existing(let id) = $0 { return id }; return nil }
    }

    var canApply: Bool {
        !choices.contains(.review) && selected.count == Set(selected).count
    }

    var omitted: [FilmScene] {
        let used = Set(selected)
        return original.scenes.filter { !$0.archived && !used.contains($0.id) &&
            ($0.anchor != nil || original.screenplay == nil) }
    }

    // The neighbouring scene and matching lines are hints only. Never assign an ambiguous ID.
    func suggestions(_ index: Int) -> [FilmScene] {
        let current = blocks[index]
        let lines = Set(current.body.map(\.text).filter { $0.count >= 12 })
        let ranked = original.scenes.enumerated().map { offset, scene -> (FilmScene, Int) in
            let candidate = prior[scene.id]
            var score = ScriptBlock.key(candidate?.heading.text ?? scene.setting) == ScriptBlock.key(current.heading.text) ? 4 : 0
            if let candidate {
                score += min(10, candidate.body.filter { lines.contains($0.text) }.count)
            }
            for delta in [-1, 1] where choices.indices.contains(index+delta) && original.scenes.indices.contains(offset+delta) {
                if choices[index+delta] == .existing(original.scenes[offset+delta].id) { score += 1 }
            }
            return (scene, score)
        }
        return ranked.sorted { $0.1 > $1.1 }.map(\.0)
    }

    func summary(_ index: Int) -> String {
        switch choices[index] {
        case .new: return "New scene"
        case .review: return "Choose a match"
        case .existing(let id):
            guard let oldIndex = original.scenes.firstIndex(where: { $0.id == id }) else { return "Unknown" }
            if original.scenes[oldIndex].archived { return "Reinstated" }
            let edited = prior[id]?.fingerprint != blocks[index].fingerprint
            if oldIndex != index { return edited ? "Moved and edited" : "Moved" }
            return edited ? "Edited" : "Unchanged"
        }
    }

    func applying(file: FilmFile) throws -> Film {
        guard canApply, choices.count == blocks.count else { throw DraftError.mapping }
        var film = original
        if let old = film.screenplay { film.files.removeAll { $0.id == old.fileID } }
        film.files.append(file)
        film.screenplay = Screenplay(filename: draft.filename, fileID: file.id, paragraphs: draft.paragraphs)
        let removed = Set(omitted.map(\.id))
        let used = Set(selected)
        let retained = original.scenes.filter { !used.contains($0.id) }.map { scene -> FilmScene in
            var copy = scene
            if removed.contains(scene.id) { copy.archived = true }
            copy.anchor = nil
            return copy
        }
        // Reserve manual labels first. An archived scene's array offset no longer
        // represents its previous position, so give it a fresh ordinal on return.
        let customLabels = Set(original.scenes.enumerated().compactMap { index, scene -> String? in
            guard !scene.archived else { return nil }
            if used.contains(scene.id) {
                return scene.number == String(format: "%02d", index + 1) ? nil : scene.number
            }
            return removed.contains(scene.id) ? nil : scene.number
        })
        var ordinal = 0
        func nextNumber() -> String {
            repeat { ordinal += 1 } while customLabels.contains(String(format: "%02d", ordinal))
            return String(format: "%02d", ordinal)
        }
        film.scenes = try blocks.enumerated().map { index, block in
            var scene: FilmScene
            switch choices[index] {
            case .review: throw DraftError.mapping
            case .new:
                scene = FilmScene(number: nextNumber(), name: block.heading.text, setting: block.setting)
            case .existing(let id):
                guard let oldIndex = original.scenes.firstIndex(where: { $0.id == id }) else { throw DraftError.mapping }
                scene = original.scenes[oldIndex]
                if scene.archived || scene.number == String(format: "%02d", oldIndex+1) {
                    scene.number = nextNumber()
                } else {
                    ordinal += 1
                }
                if scene.name == prior[id]?.heading.text { scene.name = block.heading.text }
                scene.setting = block.setting
            }
            scene.anchor = block.id
            scene.archived = false
            return scene
        }
        film.scenes.append(contentsOf: retained)
        try film.validate()
        return film
    }
}

// Created locally by Tools/prepare_datura.py. No film text or PDFs in version control.
struct DaturaSeed: Decodable {
    struct Source: Decodable {
        let filename: String
        let digest: String
        func url(in directory: URL) throws -> URL {
            guard !filename.isEmpty, !filename.contains("/"), filename != ".", filename != ".." else {
                throw DraftError.seed
            }
            return directory.appendingPathComponent(filename)
        }
    }
    struct Row: Decodable { let label, text: String }
    struct Entry: Decodable { let name: String; let notes: String?; let scenes: [Int] }
    struct Role: Decodable { let character, requirement: String }
    let script, pdf: Source
    let scenes: [[Row]]
    let props, locations: [Entry]
    let casting: [Role]

    func prepare(_ current: Film, in directory: URL, files: FilmFiles) throws -> Film {
        let draft = try Draft(url: script.url(in: directory))
        let pdfBytes = try Data(contentsOf: pdf.url(in: directory))
        let headings = ScriptBlock.split(draft.paragraphs)
        let template = FilmScene.datura
        guard current.screenplay == nil, current.scenes.count == template.count,
              headings.count == template.count, scenes.count == 9, locations.count == 18,
              casting.count == 7, current.props.isEmpty, current.locations.isEmpty,
              current.casting.isEmpty, current.documents.isEmpty, current.files.isEmpty,
              pdfBytes.starts(with: Data("%PDF-".utf8)) else { throw DraftError.seed }
        for i in template.indices {
            let scene = current.scenes[i]
            guard scene.number == template[i].number, scene.name == template[i].name,
                  scene.setting == template[i].setting, scene.categories.isEmpty,
                  !scene.archived, scene.anchor == nil,
                  ScriptBlock.key(headings[i].heading.text) == ScriptBlock.key(template[i].setting)
            else { throw DraftError.seed }
        }
        let scriptFile = try files.store(draft.bytes, kind: .screenplay)
        let pdfFile = try files.store(pdfBytes, kind: .pdf)
        guard scriptFile.sha256 == script.digest, pdfFile.sha256 == pdf.digest else { throw DraftError.seed }
        var result = current
        result.files = [scriptFile, pdfFile]
        result.documents = [FilmDocument(name: pdf.filename, fileID: pdfFile.id)]
        result.screenplay = Screenplay(filename: script.filename, fileID: scriptFile.id, paragraphs: draft.paragraphs)
        result.props = props.map { Prop(name: $0.name, notes: $0.notes ?? "") }
        result.locations = locations.map { Location(name: $0.name) }
        result.casting = casting.map { CastingEntry(character: $0.character, requirement: $0.requirement) }
        for i in template.indices {
            result.scenes[i].anchor = headings[i].id
            var categories: [BreakdownCategory] = []
            if i >= 2 {
                categories = scenes[i-2].map { row in
                    BreakdownCategory(label: row.label, kind: .plain,
                                      items: row.text == "None" ? [] : [BreakdownItem(value: .text(row.text))])
                }
            }
            let inventory = props.indices.filter { props[$0].scenes.contains(i+1) }
                .map { BreakdownItem(value: .prop(result.props[$0].id)) }
            let places = locations.indices.filter { locations[$0].scenes.contains(i+1) }
                .map { BreakdownItem(value: .location(result.locations[$0].id)) }
            if !inventory.isEmpty { categories.append(BreakdownCategory(label: "Prop Inventory", kind: .props, items: inventory)) }
            if !places.isEmpty { categories.append(BreakdownCategory(label: "Locations", kind: .locations, items: places)) }
            result.scenes[i].categories = categories
        }
        try result.validate()
        return result
    }
}
