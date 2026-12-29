import SwiftUI
import BrimCore

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var kcal = 0
    @State private var protein = 0
    @State private var appearance = Appearance.auto

    var body: some View {
        NavigationStack {
            Form {
                Section("Daily calorie limit") {
                    TextField("kcal", value: $kcal, format: .number.grouping(.never))
                        .keyboardType(.numberPad)
                }
                Section("Daily protein goal (g)") {
                    TextField("grams", value: $protein, format: .number.grouping(.never))
                        .keyboardType(.numberPad)
                }
                Section {
                    Picker("Appearance", selection: $appearance) {
                        Text("Auto").tag(Appearance.auto)
                        Text("Light").tag(Appearance.light)
                        Text("Dark").tag(Appearance.dark)
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Appearance")
                } footer: {
                    Text("Auto turns dark from sunset to sunrise in Sofia.")
                }
            }
            .navigationTitle("Your goals")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        model.save(kcal: kcal, protein: protein, appearance: appearance)
                        dismiss()
                    }
                    .disabled(kcal < 1 || protein < 1)
                }
            }
        }
        .fontDesign(.rounded)
        .onAppear {
            let goal = model.data.goal(on: Date())
            kcal = goal.kcal
            protein = goal.protein
            appearance = model.data.appearance
        }
    }
}
