import Foundation

struct EditError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }

    func required(_ field: String) throws -> String {
        guard !trimmed.isEmpty else { throw EditError("Enter \(field).") }
        return trimmed
    }

    func matchesName(_ other: String) -> Bool {
        trimmed.localizedCaseInsensitiveCompare(other.trimmed) == .orderedSame
    }
}

extension Array where Element: Identifiable, Element.ID == UUID {
    mutating func update(_ id: UUID, _ edit: (inout Element) throws -> Void) throws {
        guard let index = firstIndex(where: { $0.id == id }) else { throw FilmError.stale }
        try edit(&self[index])
    }

    mutating func put(_ value: Element) {
        if let index = firstIndex(where: { $0.id == value.id }) { self[index] = value }
        else { append(value) }
    }
}

extension Film {
    var nextSceneNumber: String {
        let labels = Set(scenes.map(\.number))
        var index = scenes.filter { !$0.archived }.count + 1
        while labels.contains(String(format: "%02d", index)) { index += 1 }
        return String(format: "%02d", index)
    }

    mutating func saveScene(_ draft: FilmScene) throws {
        var scene = draft
        scene.number = try draft.number.required("a scene number")
        scene.name = try draft.name.required("a scene name")
        scene.setting = draft.setting.trimmed
        guard !scenes.contains(where: { !$0.archived && $0.id != scene.id && $0.number.matchesName(scene.number) })
        else { throw EditError("That scene number is already in use.") }
        if scenes.contains(where: { $0.id == scene.id }) {
            try scenes.update(scene.id) {
                $0.number = scene.number
                $0.name = scene.name
                $0.setting = scene.setting
            }
        } else {
            let index = scenes.firstIndex {
                $0.archived || $0.number.localizedStandardCompare(scene.number) == .orderedDescending
            } ?? scenes.endIndex
            scenes.insert(scene, at: index)
        }
    }

    mutating func saveProp(_ draft: Prop, links: Set<UUID>) throws {
        var value = draft
        value.name = try value.name.required("a prop name")
        if let count = value.quantity, count < 0 { throw EditError("Use a non-negative quantity.") }
        guard !props.contains(where: { $0.id != value.id && $0.name.matchesName(value.name) })
        else { throw EditError("This prop already exists. Link the existing prop instead.") }
        props.put(value)
        try setLinks(.prop(value.id), to: links)
    }

    mutating func saveLocation(_ draft: Location, links: Set<UUID>) throws {
        var value = draft
        value.name = try value.name.required("a location name")
        value.mapLink = value.mapLink.trimmed
        if !value.mapLink.isEmpty {
            guard let url = URL(string: value.mapLink), ["https", "http"].contains(url.scheme?.lowercased() ?? ""),
                  url.host?.isEmpty == false else { throw EditError("Enter a full map link starting with https://.") }
        }
        guard !locations.contains(where: { $0.id != value.id && $0.name.matchesName(value.name) })
        else { throw EditError("This location already exists. Link the existing location instead.") }
        locations.put(value)
        try setLinks(.location(value.id), to: links)
        discardUnusedReferences()
    }

    // Only the active scene selection is editable. Preserve links to archived scenes.
    mutating func setLinks(_ resource: BreakdownValue, to selected: Set<UUID>) throws {
        let kind: BreakdownCategory.Kind
        switch resource {
        case .prop(let id) where props.contains(where: { $0.id == id }): kind = .props
        case .location(let id) where locations.contains(where: { $0.id == id }): kind = .locations
        default: throw FilmError.invalidLink
        }
        guard selected.isSubset(of: Set(scenes.map(\.id))) else { throw FilmError.stale }
        for i in scenes.indices where !scenes[i].archived {
            let included = selected.contains(scenes[i].id)
            let category = scenes[i].categories.firstIndex { $0.items.contains { $0.value == resource } }
            if let category {
                if !included { scenes[i].categories[category].items.removeAll { $0.value == resource } }
            } else if included {
                if !scenes[i].categories.contains(where: { $0.kind == kind }) {
                    scenes[i].categories.append(BreakdownCategory(
                        label: kind == .props ? "Prop Inventory" : "Locations", kind: kind))
                }
                guard let index = scenes[i].categories.firstIndex(where: { $0.kind == kind })
                else { throw FilmError.invalidLink }
                scenes[i].categories[index].items.append(BreakdownItem(value: resource))
            }
        }
    }

    mutating func setLink(_ resource: BreakdownValue, sceneID: UUID, linked: Bool) throws {
        var ids = Set(scenes(linkedTo: resource).map(\.id))
        if linked { ids.insert(sceneID) } else { ids.remove(sceneID) }
        try setLinks(resource, to: ids)
    }

    // Leave immutable bytes on disk for restore and screenplay rollback.
    mutating func discardUnusedReferences() {
        let retained = Set(documents.map(\.fileID) + locations.flatMap(\.photoIDs))
        files.removeAll { $0.kind != .screenplay && !retained.contains($0.id) }
    }
}

extension FilmScene {
    mutating func saveCategory(_ draft: BreakdownCategory) throws {
        var category = draft
        category.label = try draft.label.required("a category name")
        guard !categories.contains(where: { $0.id != category.id && $0.label.matchesName(category.label) })
        else { throw EditError("That category already exists.") }
        if category.kind == .plain && ["Prop Inventory", "Locations"].contains(where: category.label.matchesName) {
            throw EditError("Use the shared prop or location controls to link these items.")
        }
        categories.put(category)
    }

    mutating func saveShot(_ draft: Shot) throws {
        let label = try draft.number.required("a shot number")
        if shots.contains(where: { $0.id == draft.id }) {
            try shots.update(draft.id) {
                $0.number = label
                $0.description = draft.description.trimmed
                $0.status = draft.status
            }
        } else {
            guard !wrapped else { throw EditError("Reopen this scene to add a shot.") }
            shots.append(Shot(id: draft.id, number: label, description: draft.description.trimmed, status: draft.status))
        }
    }

    mutating func saveTake(_ draft: Take, shotID: UUID) throws {
        let closed = wrapped
        try shots.update(shotID) { shot in
            if shot.takes.contains(where: { $0.id == draft.id }) {
                try shot.takes.update(draft.id) { $0 = draft }
            } else {
                guard !closed else { throw EditError("Reopen this scene to add a take.") }
                guard draft.number == shot.nextTakeNumber else { throw FilmError.stale }
                shot.logTake(id: draft.id, favourite: draft.favourite, notes: draft.notes, filename: draft.filename)
            }
        }
    }
}
