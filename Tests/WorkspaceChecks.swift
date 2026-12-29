@main
struct WorkspaceChecks {
    static func main() {
        let scenes = FilmScene.datura
        precondition(scenes.count == 11)
        precondition(Set(scenes.map(\.id)).count == scenes.count)
        precondition(scenes[3].name == "Apartment Search")
        precondition(scenes[2].setting == scenes[4].setting && scenes[2].id != scenes[4].id)
        precondition(scenes[7].setting == scenes[8].setting && scenes[7].id != scenes[8].id)
        precondition(Stage.allCases.map(\.rawValue) ==
            ["Script", "Pre-production", "Production", "Post-production"])
        precondition(Resource.allCases.map(\.rawValue) ==
            ["Screenplay", "Documents", "Prop Inventory", "Locations", "Casting & Crew"])
        print("Slate navigation checks passed.")
    }
}
