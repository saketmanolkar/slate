import SwiftUI

struct FilmActions {
    let show: (Workspace) -> Void
    let stage: (Stage) -> Void
    let move: (Int) -> Void
    let addScene: () -> Void
    let addPDF: () -> Void
    let editScene: (() -> Void)?
}

struct ShootActions {
    let addShot: (() -> Void)?
    let addTake: (() -> Void)?
    let editShot: (() -> Void)?
    let move: (Int) -> Void
}

private struct FilmActionKey: FocusedValueKey { typealias Value = FilmActions }
private struct ShootActionKey: FocusedValueKey { typealias Value = ShootActions }

extension FocusedValues {
    var filmActions: FilmActions? {
        get { self[FilmActionKey.self] }
        set { self[FilmActionKey.self] = newValue }
    }

    var shootActions: ShootActions? {
        get { self[ShootActionKey.self] }
        set { self[ShootActionKey.self] = newValue }
    }
}

struct FilmCommands: Commands {
    @FocusedValue(\.filmActions) private var film
    @FocusedValue(\.shootActions) private var shoot

    var body: some Commands {
        CommandMenu("Film") {
            Button("Scenes") { film?.show(.scenes) }.keyboardShortcut("0")
            Button("Resources") { film?.show(.resources) }.keyboardShortcut("5")
            Divider()
            Button("Script") { film?.stage(.script) }.keyboardShortcut("1")
            Button("Pre-production") { film?.stage(.pre) }.keyboardShortcut("2")
            Button("Production") { film?.stage(.shoot) }.keyboardShortcut("3")
            Button("Post-production") { film?.stage(.post) }.keyboardShortcut("4")
            Divider()
            Button("Previous Scene") { film?.move(-1) }.keyboardShortcut(.upArrow, modifiers: [.command, .option])
            Button("Next Scene") { film?.move(1) }.keyboardShortcut(.downArrow, modifiers: [.command, .option])
            Button("Add Scene…") { film?.addScene() }.keyboardShortcut("n", modifiers: [.command, .shift])
            Button("Edit Scene…") { film?.editScene?() }.disabled(film?.editScene == nil).keyboardShortcut("e")
            Button("Add Document…") { film?.addPDF() }.keyboardShortcut("o", modifiers: [.command, .shift])
        }
        CommandMenu("Shoot") {
            Button("Add Shot…") { shoot?.addShot?() }.disabled(shoot?.addShot == nil)
                .keyboardShortcut("n", modifiers: [.command, .option])
            Button("Edit Shot…") { shoot?.editShot?() }.disabled(shoot?.editShot == nil)
                .keyboardShortcut("e", modifiers: [.command, .option])
            Button("Log Take…") { shoot?.addTake?() }.disabled(shoot?.addTake == nil)
                .keyboardShortcut(.return, modifiers: .command)
            Divider()
            Button("Previous Shot") { shoot?.move(-1) }.disabled(shoot == nil)
                .keyboardShortcut("[", modifiers: .command)
            Button("Next Shot") { shoot?.move(1) }.disabled(shoot == nil)
                .keyboardShortcut("]", modifiers: .command)
        }
    }
}
