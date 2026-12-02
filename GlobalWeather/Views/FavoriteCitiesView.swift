import SwiftUI
import SwiftData

struct FavoriteCitiesView: View {

    @Environment(\.modelContext)
    private var modelContext

    @Environment(\.dismiss)
    private var dismiss

    @Query(sort: \FavoriteCity.name)
    private var cities: [FavoriteCity]

    @State private var showError = false

    let onSelect: (String) -> Void

    var body: some View {

        NavigationStack {

            Group {
                if cities.isEmpty {

                    ContentUnavailableView(
                        "Немає улюблених міст",
                        systemImage: "heart",
                        description: Text(
                            "Додайте місто на головному екрані."
                        )
                    )

                } else {

                    List {

                        ForEach(cities) { city in

                            Button {

                                onSelect(city.searchQuery)
                                dismiss()

                            } label: {

                                HStack(spacing: 15) {

                                    Image(systemName: "location.circle.fill")
                                        .font(.title)
                                        .foregroundStyle(.blue)

                                    VStack(
                                        alignment: .leading,
                                        spacing: 5
                                    ) {

                                        Text(city.name)
                                            .font(.headline)

                                        Text(city.country)
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 8)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete(perform: deleteCities)
                    }
                }
            }
            .navigationTitle("Улюблені міста")
            .toolbar {

                ToolbarItem(
                    placement: .topBarLeading
                ) {
                    Button("Закрити") {
                        dismiss()
                    }
                }

                ToolbarItem(
                    placement: .topBarTrailing
                ) {
                    if !cities.isEmpty {
                        EditButton()
                    }
                }
            }
            .alert(
                "Не вдалося видалити місто",
                isPresented: $showError
            ) {
                Button("OK", role: .cancel) {}
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Видалення міст

    private func deleteCities(
        at offsets: IndexSet
    ) {

        let citiesToDelete = offsets.map {
            cities[$0]
        }

        for city in citiesToDelete {
            modelContext.delete(city)
        }

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            showError = true
        }
    }
}

#Preview {
    FavoriteCitiesView { _ in }
        .modelContainer(
            for: FavoriteCity.self,
            inMemory: true
        )
}
