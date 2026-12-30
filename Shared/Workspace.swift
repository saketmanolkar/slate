import Foundation

struct FilmScene: Identifiable, Codable, Equatable {
    var id = UUID()
    var number: String
    var name: String
    var setting: String
    var anchor: UUID?
    var archived = false
    var wrapped = false
    var preNotes = ""
    var postNotes = ""
    var categories: [BreakdownCategory] = []
    var shots: [Shot] = []

    // Initial index only. Preserve these IDs and edits during the Phase 3 import.
    static var datura: [FilmScene] {
        [
            FilmScene(number: "01", name: "Black Void", setting: "INT. Black void · Timeless"),
            FilmScene(number: "02", name: "Streetlamp", setting: "EXT. City street · Night"),
            FilmScene(number: "03", name: "Apartment Hallway", setting: "INT. Apartment hallway · Night"),
            FilmScene(number: "04", name: "Apartment Search", setting: "INT. Apartment · Continued"),
            FilmScene(number: "05", name: "Elevator", setting: "INT. Apartment hallway · Night"),
            FilmScene(number: "06", name: "Moped Departure", setting: "EXT. Apartment building · Night"),
            FilmScene(number: "07", name: "Motorcycle Accident", setting: "EXT. City street · Night"),
            FilmScene(number: "08", name: "Hospital Callback", setting: "EXT. Another city street · Night"),
            FilmScene(number: "09", name: "Crossroads", setting: "EXT. Another city street · Night"),
            FilmScene(number: "10", name: "Abandoned Building", setting: "EXT. Abandoned building · Night"),
            FilmScene(number: "11", name: "Hostage Reveal", setting: "INT. Abandoned building · Night")
        ]
    }
}

enum Stage: String, CaseIterable {
    case script = "Script"
    case pre = "Pre-production"
    case shoot = "Production"
    case post = "Post-production"

    var description: String {
        switch self {
        case .script: "Read the full screenplay from this scene."
        case .pre: "Scene breakdown and edit notes."
        case .shoot: "Shots, takes and scene wrap."
        case .post: "Edit notes and favourite takes grouped by shot."
        }
    }
}

enum Resource: String, CaseIterable, Identifiable {
    var id: Self { self }
    case screenplay = "Screenplay"
    case documents = "Documents"
    case props = "Prop Inventory"
    case locations = "Locations"
    case casting = "Casting & Crew"

    var symbol: String {
        switch self {
        case .screenplay: "doc.text"
        case .documents: "folder"
        case .props: "shippingbox"
        case .locations: "map"
        case .casting: "person.2"
        }
    }
}

enum Workspace: String, CaseIterable {
    case scenes = "Scenes"
    case resources = "Resources"
}
