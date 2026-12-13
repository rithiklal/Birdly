import SwiftUI
import PanchapakshiCore

/// Changes the app's place: current location or a searched city.
struct LocationPickerView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        LocationSearchSheet(title: "Location", allowsCurrentLocation: true) { place in
            app.place = place
        }
    }
}

struct LocationSearchSheet: View {
    var title: String
    var allowsCurrentLocation = true
    var onPick: (Place) -> Void

    @Environment(\.dismiss) private var dismiss
    @StateObject private var location = LocationService()
    @State private var query = ""
    @State private var results: [Place] = []
    @State private var searching = false

    var body: some View {
        NavigationStack {
            List {
                if allowsCurrentLocation {
                    Section {
                        Button {
                            location.requestCurrentPlace { place in
                                onPick(place)
                                dismiss()
                            }
                        } label: {
                            HStack {
                                Label("Use my current location", systemImage: "location.fill")
                                Spacer()
                                if location.isLocating { ProgressView() }
                            }
                        }
                        if let msg = location.errorMessage {
                            Text(msg).font(.footnote).foregroundStyle(Theme.muted)
                        }
                    }
                }
                Section(results.isEmpty ? "" : "Results") {
                    ForEach(results, id: \.self) { place in
                        Button {
                            onPick(place)
                            dismiss()
                        } label: {
                            VStack(alignment: .leading) {
                                Text(place.name)
                                Text(place.timeZoneID).font(.caption).foregroundStyle(Theme.muted)
                            }
                        }
                    }
                    if searching { ProgressView() }
                    if !searching && results.isEmpty && query.count >= 2 {
                        Text("No places found").foregroundStyle(Theme.muted)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppBackground())
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search city or town")
            .task(id: query) {
                guard query.count >= 2 else { results = []; return }
                try? await Task.sleep(for: .milliseconds(400))
                if Task.isCancelled { return }
                searching = true
                results = await LocationService.search(query)
                searching = false
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}
