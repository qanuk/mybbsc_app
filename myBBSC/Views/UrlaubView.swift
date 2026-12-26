import SwiftUI

struct UrlaubView: View {
    @EnvironmentObject var store: AppStore
    @State private var showForm = false

    private var taken: Int { store.vacations.filter { $0.kind == .urlaub && $0.state == .genehmigt }.reduce(0) { $0 + $1.days } }
    private var pending: Int { store.vacations.filter { $0.kind == .urlaub && $0.state == .beantragt }.reduce(0) { $0 + $1.days } }
    private var total: Int { store.profile?.vacationDays ?? 0 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let notice = store.notice { HintBox(notice) }
                HStack(spacing: 8) {
                    StatTile(label: "Anspruch", value: "\(total)")
                    StatTile(label: "Genommen", value: "\(taken)")
                    StatTile(label: "Offen", value: "\(pending)")
                    StatTile(label: "Rest", value: "\(total - taken - pending)")
                }
                SectionLabel("Anträge")
                ForEach(store.vacations) { request in
                    HStack(spacing: 10) {
                        Text(request.kind.rawValue).font(.system(size: 14, weight: .semibold))
                        Text(range(request)).font(.system(size: 12)).foregroundStyle(Theme.muted).lineLimit(1)
                        Spacer(minLength: 4)
                        Text("\(request.days) Tage").font(.system(size: 12)).foregroundStyle(Theme.muted)
                        StateBadge(text: request.state.rawValue, color: request.state.color)
                    }
                    .padding(.horizontal, 12)
                    .frame(minHeight: 52)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
                }
            }
            .padding(20)
        }
        .navigationTitle("Urlaub")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showForm = true } label: { Image(systemName: "plus.circle.fill") }
                    .accessibilityLabel("Neuer Antrag")
            }
        }
        .sheet(isPresented: $showForm) { UrlaubsantragView(rest: total - taken - pending) }
    }

    private func range(_ request: VacationRequest) -> String {
        request.from.sameDay(as: request.to)
            ? Fmt.day.string(from: request.from)
            : "\(Fmt.day.string(from: request.from)) – \(Fmt.day.string(from: request.to))"
    }
}

struct UrlaubsantragView: View {
    let rest: Int
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var draft = VacationRequest(id: 0, kind: .urlaub, from: Date(), to: Date(), note: "")

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    SheetHeader(title: "Neuer Antrag")
                    Picker("Art", selection: $draft.kind) {
                        ForEach(VacationKind.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    DatePicker("Von", selection: $draft.from, displayedComponents: .date)
                    DatePicker("Bis", selection: $draft.to, in: draft.from..., displayedComponents: .date)
                    HStack {
                        Text("Arbeitstage").foregroundStyle(Theme.muted)
                        Spacer()
                        Text("\(draft.days) Tage").fontWeight(.bold)
                    }
                    .font(.system(size: 14))
                    .card(padding: 12)
                    LabeledField(label: "Beschreibung", text: $draft.note)
                    if draft.kind == .urlaub {
                        Text("Nach dem Antrag bleiben \(rest - draft.days) Resttage. Der Antrag geht an Adrien und Daniel zur Genehmigung.")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.button)
                            .card(Theme.brand.opacity(0.08), border: .clear, padding: 12)
                    }
                }
                .font(.system(size: 15, weight: .semibold))
                .environment(\.locale, Locale(identifier: "de_DE"))
                .padding(20)
            }
            FooterBar {
                Button("Abbrechen") { dismiss() }.buttonStyle(SecondaryButtonStyle())
            } right: {
                Button("Antrag einreichen") {
                    store.request(draft)
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .foregroundStyle(Theme.ink)
        .onChange(of: draft.from) { _, newValue in
            if draft.to < newValue { draft.to = newValue }
        }
    }
}
