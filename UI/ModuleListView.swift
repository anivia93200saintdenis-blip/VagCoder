import SwiftUI

// Vue principale des options de codage, triées par catégorie
struct ModuleListView: View {
    let carModel: CarModel

    @State private var selectedCategory: OptionCategory? = nil
    @State private var searchText = ""

    var options: [CodingOption] {
        VAGCodingCatalog.options(for: carModel)
    }

    var filteredOptions: [CodingOption] {
        var result = options
        if let cat = selectedCategory {
            result = result.filter { $0.category == cat }
        }
        if !searchText.isEmpty {
            result = result.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.description.localizedCaseInsensitiveContains(searchText)
            }
        }
        return result
    }

    var availableCategories: [OptionCategory] {
        Array(Set(options.map { $0.category })).sorted { $0.rawValue < $1.rawValue }
    }

    var body: some View {
        VStack(spacing: 0) {

            // Barre info voiture
            CarInfoBanner(carModel: carModel)

            // Filtres par catégorie
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    CategoryChip(title: "Tout", isSelected: selectedCategory == nil) {
                        selectedCategory = nil
                    }
                    ForEach(availableCategories, id: \.self) { cat in
                        CategoryChip(title: cat.rawValue, isSelected: selectedCategory == cat) {
                            selectedCategory = selectedCategory == cat ? nil : cat
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }

            Divider()

            // Liste des options
            if filteredOptions.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("Aucune option trouvée")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(filteredOptions) { option in
                    OptionToggleRow(option: option)
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
                .listStyle(.plain)
                .searchable(text: $searchText, prompt: "Rechercher une option...")
            }
        }
        .navigationTitle(carModel.displayName)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Bannière info voiture
struct CarInfoBanner: View {
    let carModel: CarModel

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "car.fill")
                .foregroundStyle(.blue)
            VStack(alignment: .leading, spacing: 2) {
                Text(carModel.displayName)
                    .font(.subheadline.weight(.medium))
                Text("Radio : \(carModel.radioSystem.rawValue)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.blue.opacity(0.08))
    }
}

// MARK: - Chip catégorie
struct CategoryChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(isSelected ? .semibold : .regular))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.blue : Color(.systemGray5), in: Capsule())
                .foregroundStyle(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
    }
}
