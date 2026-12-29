# Slate

Slate is a personal, offline filmmaking companion for one filmmaker working on **DATURA**. Slate is the product name. DATURA is the film title. Keep both distinct throughout the UI, documentation and project configuration.

## Start here

| To understand | Read |
| --- | --- |
| What the filmmaker wants to do | [Product requirements](Documentation/ProductRequirements.md) |
| What the iPhone design established and what the Mac still needs | [Design system](Documentation/DesignSystem.md) |
| Which work belongs to each platform | [Architecture](Documentation/Architecture.md) |
| Which data must survive a change of draft | [Data models](Documentation/DataModels.md) |
| How the two devices exchange work | [Synchronisation](Documentation/Synchronisation.md) |
| Where to resume, what to test and what remains undecided | [Development roadmap](Documentation/DevelopmentRoadmap.md) |

## Working agreement

- Both prototype directions are approved. Work one phase at a time. Check the roadmap and README for verification results before resuming.
- Work in small, testable steps. Keep decisions, implementation proposals and verified results distinct. Update the relevant document and roadmap when a decision changes.
- Use shared Swift business logic and platform-specific SwiftUI. A filmmaker must be able to log a take without a connection, camera integration or required notes.
- Keep imports, uploads and downloads separate. Opening the app saves nothing to the server. Protect local work on every error path.
- Treat the screenplay, PDFs and photos as private source material. Keep originals unchanged. Use copies for tests and synthetic data for shared examples. Never ship prototype takes as real records.
- The working directory and independent Git root are Slate. Check the Git root before staging. The parent folder belongs to a separate home-directory repository. Exclude credentials, film sources, local stores and backups.
- Describe what was checked and distinguish simulations from physical device tests. Avoid claiming a feature works based on a visual prototype alone.
