import SwiftUI
import BrimCore

struct EntryList: View {
    let entries: [Entry]
    let past: Bool
    let edit: (Entry) -> Void
    let delete: (Entry.ID) -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = Theme.of(scheme)
        if entries.isEmpty {
            Text(past ? "Nothing was logged this day." : "Nothing yet. Log food to start filling.")
                .font(.subheadline)
                .foregroundStyle(theme.soft)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 32)
        } else {
            List(entries) { entry in
                Button { edit(entry) } label: { row(entry, theme: theme) }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.clear)
                    .listRowSeparatorTint(theme.ink.opacity(0.1))
                    .listRowInsets(EdgeInsets(top: 8, leading: 22, bottom: 8, trailing: 22))
                    .swipeActions { Button("Delete", role: .destructive) { delete(entry.id) } }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
    }

    private func row(_ entry: Entry, theme: Theme) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.name.isEmpty ? "Quick add" : entry.name).font(.body.weight(.medium)).lineLimit(1)
                Text(entry.date, format: .dateTime.hour().minute()).font(.caption).foregroundStyle(theme.soft)
            }
            Spacer()
            Text(verbatim: "\(entry.kcal) kcal").monospacedDigit()
            Text("\(entry.protein) g").monospacedDigit().fontWeight(.semibold)
                .frame(minWidth: 52, alignment: .trailing)
        }
        .foregroundStyle(theme.ink)
        .contentShape(Rectangle())
    }
}
