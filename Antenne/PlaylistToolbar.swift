import AntenneCore
import SwiftUI

/// Boutons « Actualiser » et « Renommer » de la playlist ouverte, dans sa barre d'outils : les mêmes
/// actions que le menu de la barre latérale, mais visibles sans clic droit ni appui long.
struct PlaylistToolbar: ToolbarContent {
    let playlist: Playlist
    @Binding var renaming: Bool
    let refresh: () -> Void
    let isRefreshing: Bool

    var body: some ToolbarContent {
        ToolbarItemGroup {
            if playlist.isRemote {
                Button(action: refresh) {
                    Label("Actualiser", systemImage: "arrow.clockwise")
                }
                .help("Recharger les chaînes depuis le fournisseur")
                .disabled(isRefreshing)
            }
            Button { renaming = true } label: {
                Label("Renommer", systemImage: "pencil")
            }
            .help("Renommer la playlist")
        }
    }
}

/// Ajoute la barre d'outils de la playlist, avec la saisie du nouveau nom et l'erreur d'actualisation.
struct PlaylistActions: ViewModifier {
    @Environment(PlaylistStore.self) private var store
    let playlist: Playlist
    @State private var renaming = false
    @State private var newName = ""
    @State private var errorMessage: String?

    func body(content: Content) -> some View {
        content
            .toolbar {
                PlaylistToolbar(
                    playlist: playlist,
                    renaming: $renaming,
                    refresh: refresh,
                    isRefreshing: store.refreshing.contains(playlist.id)
                )
            }
            .onChange(of: renaming) { if renaming { newName = playlist.name } }
            .alert("Renommer la playlist", isPresented: $renaming) {
                TextField("Nom", text: $newName)
                Button("Annuler", role: .cancel) {}
                Button("Renommer") { store.rename(playlist.id, to: newName) }
            }
            .alert("Actualisation impossible", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
    }

    private func refresh() {
        Task {
            do { try await store.refresh(playlist.id) } catch { errorMessage = error.localizedDescription }
        }
    }
}

extension View {
    func playlistActions(_ playlist: Playlist) -> some View {
        modifier(PlaylistActions(playlist: playlist))
    }
}
