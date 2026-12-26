import SwiftUI

struct FAQView: View {
    @EnvironmentObject var store: AppStore
    @State private var search = ""
    @State private var openID: UUID?

    private var sections: [FAQSection] {
        guard !search.isEmpty else { return store.faq }
        return store.faq.compactMap { section -> FAQSection? in
            let items = section.items.filter {
                $0.question.localizedCaseInsensitiveContains(search) || $0.answer.localizedCaseInsensitiveContains(search)
            }
            return items.isEmpty ? nil : FAQSection(title: section.title, items: items)
        }
    }

    /// Fett und Links aus dem Text (Markdown), Zeilenumbrüche bleiben erhalten.
    private static func formatted(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(FAQContent.intro).font(.system(size: 14)).foregroundStyle(Theme.muted)
                ForEach(sections) { section in
                    SectionLabel(section.title).padding(.top, 4)
                    VStack(spacing: 0) {
                        ForEach(section.items) { item in
                            VStack(alignment: .leading, spacing: 8) {
                                Button {
                                    withAnimation(.easeInOut(duration: 0.2)) { openID = openID == item.id ? nil : item.id }
                                } label: {
                                    HStack(alignment: .top) {
                                        Text(item.question).font(.system(size: 15, weight: .semibold)).multilineTextAlignment(.leading)
                                        Spacer()
                                        Image(systemName: "chevron.down")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(Theme.muted)
                                            .rotationEffect(.degrees(openID == item.id ? 180 : 0))
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                if openID == item.id {
                                    Text(Self.formatted(item.answer)).font(.system(size: 14)).foregroundStyle(Color(hex: 0x4A4D57)).tint(Theme.button)
                                }
                            }
                            .padding(14)
                            .overlay(alignment: .bottom) { Rectangle().fill(Color(hex: 0xECECF1)).frame(height: 1) }
                        }
                    }
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
                }
                if sections.isEmpty {
                    Text("Keine Frage gefunden.").font(.system(size: 14)).foregroundStyle(Theme.muted)
                }
            }
            .padding(20)
        }
        .foregroundStyle(Theme.ink)
        .navigationTitle("FAQ")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $search, prompt: "Frage suchen")
    }
}
