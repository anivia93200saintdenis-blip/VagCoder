import SwiftUI

struct ModuleListView: View {
    let carModel: CarModel
    var isDemoMode: Bool = false

    @State private var selectedCategory: OptionCategory? = nil
    @State private var searchText = ""

    var allOptions: [CodingOption] {
        VAGCodingCatalog.options(for: carModel)
    }

    var filteredOptions: [CodingOption] {
        var opts = allOptions
        if let cat = selectedCategory {
            opts = opts.filter { $0.category == cat }
        }
        if !searchText.isEmpty {
            opts = opts.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.description.localizedCaseInsensitiveContains(searchText)
            }
        }
        return opts
    }

    var availableCategories: [OptionCategory] {
        let cats = Set(allOptions.map { $0.category })
        return OptionCategory.allCases.filter { cats.contains($0) }
    }

    var body: some View {
        VStack(spacing: 0) {

            // Header modèle
            CarHeaderBanner(model: carModel, isDemoMode: isDemoMode, optionCount: allOptions.count)

            // Barre de recherche
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Rechercher une option...", text: $searchText)
                    .autocorrectionDisabled()
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(10)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
            .padding(.horizontal)
            .padding(.top, 8)
            .padding(.bottom, 4)

            // Filtres catégories
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    CategoryChip(
                        title: "Tout",
                        icon: "square.grid.2x2.fill",
                        color: .gray,
                        isSelected: selectedCategory == nil
                    ) { selectedCategory = nil }

                    ForEach(availableCategories) { cat in
                        CategoryChip(
                            title: cat.rawValue,
                            icon: cat.icon,
                            color: chipColor(cat.color),
                            isSelected: selectedCategory == cat
                        ) { selectedCategory = (selectedCategory == cat) ? nil : cat }
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 6)
            }

            Divider()

            // Compteur
            HStack {
                Text("\(filteredOptions.count) option\(filteredOptions.count > 1 ? "s" : "")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if isDemoMode {
                    Label("Démo — aucune modification réelle", systemImage: "info.circle")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 4)

            // Liste
            if filteredOptions.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "magnifyingglass.circle")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                    Text("Aucune option trouvée")
                        .font(.headline)
                    Text("Essaie un autre mot-clé ou sélectionne toutes les catégories.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(filteredOptions) { option in
                            NavigationLink(destination: OptionToggleView(option: option, isDemoMode: isDemoMode)) {
                                OptionCardRow(option: option)
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal)
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
        }
        .navigationTitle("Options")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Header modèle
struct CarHeaderBanner: View {
    let model: CarModel
    let isDemoMode: Bool
    let optionCount: Int

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.blue.opacity(0.12))
                    .frame(width: 52, height: 52)
                Image(systemName: "car.side.fill")
                    .font(.title2)
                    .foregroundStyle(.blue)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(model.displayName)
                    .font(.headline)
                Text("\(optionCount) options disponibles")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if isDemoMode {
                Text("DÉMO")
                    .font(.caption2.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange, in: Capsule())
                    .foregroundStyle(.white)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
    }
}

// MARK: - Chip catégorie
struct CategoryChip: View {
    let title: String
    let icon: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.caption.weight(.semibold))
                Text(title)
                    .font(.caption.weight(.medium))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(isSelected ? color : Color(.secondarySystemBackground), in: Capsule())
            .foregroundStyle(isSelected ? .white : .primary)
            .overlay(
                Capsule().stroke(isSelected ? color : Color(.separator), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
    }
}

// MARK: - Carte option (liste)
struct OptionCardRow: View {
    let option: CodingOption

    var catColor: Color { chipColor(option.category.color) }

    var body: some View {
        HStack(spacing: 14) {
            // Icône
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(catColor.opacity(0.12))
                    .frame(width: 48, height: 48)
                Image(systemName: option.sfSymbol)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(catColor)
            }

            // Texte
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(option.name)
                        .font(.body.weight(.semibold))
                        .lineLimit(1)
                    if option.isRisky {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }
                Text(option.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                // Badge catégorie
                HStack(spacing: 4) {
                    Image(systemName: option.category.icon)
                        .font(.system(size: 9))
                    Text(option.category.rawValue)
                        .font(.system(size: 10, weight: .medium))
                }
                .foregroundStyle(catColor)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(catColor.opacity(0.1), in: Capsule())
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(0.04), radius: 4, y: 2)
    }
}

// MARK: - Helper couleur
func chipColor(_ name: String) -> Color {
    switch name {
    case "yellow":  return .yellow
    case "blue":    return .blue
    case "brown":   return .brown
    case "purple":  return .purple
    case "teal":    return .teal
    case "red":     return .red
    case "green":   return .green
    case "orange":  return .orange
    case "cyan":    return .cyan
    case "indigo":  return .indigo
    case "mint":    return .mint
    case "gray":    return .gray
    default:        return .blue
    }
}
