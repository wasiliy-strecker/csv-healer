# Third-Party Notices

CSV Healer uses third-party software under its own licenses. Those licenses continue to apply to the corresponding components and are not replaced by the repository's PolyForm license.

Direct dependencies include:

| Component | License | Purpose |
| --- | --- | --- |
| Flutter and Dart SDK | BSD-3-Clause | Cross-platform runtime and toolchain |
| `csv` | BSD-3-Clause | Standards-aware CSV parsing and writing |
| `file_selector` | BSD-3-Clause | Native file and folder dialogs |
| `flutter_riverpod` / Riverpod | MIT | State management and dependency injection |
| `go_router` | BSD-3-Clause | Adaptive application routing |
| `path` | BSD-3-Clause | Portable path handling |
| `path_provider` | BSD-3-Clause | Application-support storage location |
| `two_dimensional_scrollables` | BSD-3-Clause | Virtualized CSV preview table |
| `desktop_drop` | MIT | Desktop drag-and-drop integration |

Complete dependency versions are recorded in `pubspec.lock`. Flutter build artifacts include the license texts required by their respective packages. Review this file and generated notices before every release.
