import SwiftUI
import BrimCore

struct Draft: Equatable {
    enum Field { case kcal, protein }
    var editing: Entry?
    var kcal = ""
    var protein = ""
    var name = ""
    var field = Field.kcal

    init() {}
    init(entry: Entry) {
        editing = entry
        kcal = String(entry.kcal)
        protein = String(entry.protein)
        name = entry.name
    }

    var isEmpty: Bool { (Int(kcal) ?? 0) == 0 && (Int(protein) ?? 0) == 0 }

    mutating func type(_ digit: String) {
        let limit = field == .kcal ? 4 : 3
        var text = field == .kcal ? kcal : protein
        if text == "0" { text = "" }
        if text.count < limit { text += digit }
        if field == .kcal { kcal = text } else { protein = text }
    }

    mutating func erase() {
        if field == .kcal { _ = kcal.popLast() } else { _ = protein.popLast() }
    }
}

/// The "Log food" button, which grows into the entry sheet.
struct LogPanel: View {
    let layout: Geometry
    @Binding var draft: Draft?
    let dayTitle: String?
    let recents: [Entry]
    let add: (_ kcal: Int, _ protein: Int, _ name: String) -> Void
    let update: (Entry) -> Void
    let delete: (Entry.ID) -> Void

    @Environment(\.colorScheme) private var scheme
    @FocusState private var naming: Bool
    @State private var drag: CGFloat = 0
    @State private var taps = 0

    private var open: Bool { draft != nil }

    var body: some View {
        let theme = Theme.of(scheme)
        let repeats = draft?.editing == nil && !recents.isEmpty
        let height = min(repeats ? 610 : 534, layout.size.height - 56)
        let rect = open
            ? CGRect(x: 8, y: layout.size.height - height, width: layout.size.width - 16, height: height)
            : layout.button

        ZStack(alignment: .top) {
            if open {
                Color.black.opacity(0.28)
                    .frame(width: layout.size.width, height: layout.size.height * 1.4)
                    .position(x: layout.size.width / 2, y: layout.size.height / 2)
                    .onTapGesture(perform: close)
                    .transition(.opacity)
                    .accessibilityHidden(true)
            }
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: open ? 34 : 29, style: .continuous)
                    .fill(open ? theme.background : theme.ink)
                    .shadow(color: .black.opacity(open ? 0.25 : 0), radius: 30)
                if let current = draft {
                    content(current, theme: theme)
                        .transition(.opacity.animation(.easeOut(duration: 0.18)))
                } else {
                    Button {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { draft = Draft() }
                    } label: {
                        Label("Log food", systemImage: "plus")
                            .font(.headline)
                            .foregroundStyle(theme.background)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(width: rect.width, height: rect.height)
            .clipShape(RoundedRectangle(cornerRadius: open ? 34 : 29, style: .continuous))
            .position(x: rect.midX, y: rect.midY + drag)
        }
        .sensoryFeedback(.selection, trigger: taps)
    }

    private func close() {
        naming = false
        withAnimation(.spring(response: 0.42, dampingFraction: 0.85)) {
            draft = nil
            drag = 0
        }
    }

    private func content(_ current: Draft, theme: Theme) -> some View {
        VStack(spacing: 12) {
            VStack(spacing: 10) {
                Capsule().fill(theme.ink.opacity(0.18)).frame(width: 38, height: 5)
                HStack {
                    Text(current.editing != nil ? "Edit entry" : dayTitle.map { "Log for \($0)" } ?? "Log food")
                        .font(.title3.weight(.bold))
                    Spacer()
                    Button(action: close) {
                        Image(systemName: "xmark").font(.subheadline.weight(.bold))
                            .frame(width: 34, height: 34).background(theme.track, in: Circle())
                    }
                    .accessibilityLabel("Close")
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture()
                .onChanged { drag = max(0, $0.translation.height) }
                .onEnded { value in
                    if value.translation.height > 90 { close() } else { withAnimation(.spring) { drag = 0 } }
                })

            if current.editing == nil, !recents.isEmpty { chips(theme) }

            HStack(spacing: 10) {
                field(.calories, .kcal, text: current.kcal, active: current.field == .kcal, theme: theme)
                field(.protein, .protein, text: current.protein, active: current.field == .protein, theme: theme)
            }

            TextField("Name (optional)", text: Binding(get: { draft?.name ?? "" }, set: { draft?.name = $0 }))
                .focused($naming)
                .submitLabel(.done)
                .padding(.horizontal, 16).frame(height: 46)
                .background(theme.track, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            keypad(theme)

            HStack(spacing: 10) {
                if let entry = current.editing {
                    Button {
                        delete(entry.id)
                        close()
                    } label: {
                        Image(systemName: "trash").font(.headline)
                            .frame(width: 58, height: 56).background(theme.track, in: Capsule())
                    }
                    .accessibilityLabel("Delete entry")
                }
                Button(action: commit) {
                    Text(current.editing == nil ? "Add" : "Save")
                        .font(.headline)
                        .foregroundStyle(theme.background)
                        .frame(maxWidth: .infinity).frame(height: 56)
                        .background(theme.ink.opacity(current.isEmpty ? 0.3 : 1), in: Capsule())
                }
            }
            Spacer(minLength: 0)
        }
        .buttonStyle(Press())
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func chips(_ theme: Theme) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(recents) { food in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(food.name.isEmpty ? "Quick add" : food.name)
                                .font(.subheadline.weight(.semibold)).lineLimit(1)
                            Text(verbatim: "\(food.kcal) kcal, \(food.protein) g").font(.caption).foregroundStyle(theme.soft)
                        }
                        .padding(.horizontal, 14).frame(height: 52)
                        .background(theme.track, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .onTapGesture {
                            add(food.kcal, food.protein, food.name)
                            close()
                        }
                        .onLongPressGesture {
                            taps += 1
                            draft?.kcal = String(food.kcal)
                            draft?.protein = String(food.protein)
                            draft?.name = food.name
                        }
                        .accessibilityAddTraits(.isButton)
                    }
                }
            }
            Text("Tap to add again, hold to adjust.").font(.caption2).foregroundStyle(theme.soft)
        }
    }

    private func field(_ measure: Measure, _ field: Draft.Field, text: String, active: Bool, theme: Theme) -> some View {
        Button {
            naming = false
            taps += 1
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { draft?.field = field }
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                Text(text.isEmpty ? "0" : text)
                    .font(.system(size: 42, weight: .heavy, design: .rounded).width(.compressed))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .opacity(text.isEmpty ? 0.45 : 1)
                Text(measure.unit).font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(active ? Color.white : theme.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16).padding(.vertical, 8)
            .background {
                RoundedRectangle(cornerRadius: 20, style: .continuous).fill(theme.track)
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(LinearGradient(colors: measure.colors, startPoint: .top, endPoint: .bottom))
                    .opacity(active ? 1 : 0)
            }
        }
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    private func keypad(_ theme: Theme) -> some View {
        let next = draft?.field == .kcal ? "Protein" : "Calories"
        let keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "next", "0", "erase"]
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 6) {
            ForEach(keys, id: \.self) { key in
                Button {
                    naming = false
                    taps += 1
                    withAnimation(.snappy(duration: 0.2)) {
                        switch key {
                        case "next": draft?.field = draft?.field == .kcal ? .protein : .kcal
                        case "erase": draft?.erase()
                        default: draft?.type(key)
                        }
                    }
                } label: {
                    Group {
                        switch key {
                        case "next": Text(next).font(.subheadline.weight(.semibold))
                        case "erase": Image(systemName: "delete.left").font(.title3)
                        default: Text(key).font(.system(size: 28, weight: .semibold, design: .rounded))
                        }
                    }
                    .frame(maxWidth: .infinity).frame(height: 48)
                    .contentShape(Rectangle())
                }
                .accessibilityLabel(key == "erase" ? "Delete digit" : key == "next" ? next : key)
            }
        }
        .opacity(naming ? 0 : 1)
    }

    private func commit() {
        guard let current = draft, !current.isEmpty else { return }
        let kcal = Int(current.kcal) ?? 0
        let protein = Int(current.protein) ?? 0
        let name = current.name.trimmingCharacters(in: .whitespaces)
        if var entry = current.editing {
            entry.kcal = kcal
            entry.protein = protein
            entry.name = name
            update(entry)
        } else {
            add(kcal, protein, name)
        }
        close()
    }
}

struct Press: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
