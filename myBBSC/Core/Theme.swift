import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

/// Farben: Blau, Hellton und Orange von bierbachelor.com, Bubbles aus dem myBBSC-Plugin.
enum Theme {
    static let brand = Color(hex: 0x53A8CF)       // Website-Blau: Flächen, aktive Reiter, Schalter
    static let button = Color(hex: 0x2F7FA6)      // dunklere Stufe: Knöpfe mit weißer Schrift, Links
    static let pale = Color(hex: 0xE7F7F7)        // Website-Kopf
    static let orange = Color(hex: 0xFF9859)      // Website-Orange: Login-Knopf, Bubble "vor Ort"
    static let osPill = Color(hex: 0x38B5CF)      // Bubble "Osnabrück"
    static let greyPill = Color(hex: 0xE9ECEF)    // Bubble ohne Wohnort / gesamt
    static let greyPillText = Color(hex: 0x495057)
    static let joined = Color(hex: 0x1BD89E)      // "Dabei"
    static let joinedText = Color(hex: 0x0E7A58)
    static let surface = Color(hex: 0xF6F7FB)
    static let line = Color(hex: 0xE3E5EE)
    static let fieldLine = Color(hex: 0xD9DBE3)
    static let muted = Color(hex: 0x6C6F7A)
    static let ink = Color(hex: 0x141413)
    static let hintBg = Color(hex: 0xFFF6EA)
    static let hintLine = Color(hex: 0xF8D9B4)
    static let hintText = Color(hex: 0x7A4A0C)
    static let danger = Color(hex: 0xC0392B)
}

struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = Theme.button
    var height: CGFloat = 50

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(color, in: RoundedRectangle(cornerRadius: 14))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    var height: CGFloat = 50

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.fieldLine))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Kleiner Knopf (40 pt), gefüllt oder mit Rand.
struct SmallButtonStyle: ButtonStyle {
    var filled = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(filled ? Color.white : Theme.ink)
            .padding(.horizontal, 12)
            .frame(minHeight: 40)
            .background(filled ? Theme.button : Color.white, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(filled ? Theme.button : Theme.fieldLine))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

extension View {
    func card(_ background: Color = Theme.surface, border: Color = Theme.line, padding: CGFloat = 14) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(border))
    }
}

struct SectionLabel: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 12, weight: .semibold))
            .kerning(0.6)
            .foregroundStyle(Theme.muted)
    }
}

struct HintBox: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundStyle(Theme.hintText)
            .card(Theme.hintBg, border: Theme.hintLine, padding: 12)
    }
}

struct StatTile: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.system(size: 11)).foregroundStyle(Theme.muted)
            Text(value).font(.system(size: 20, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
    }
}

/// Eigener Schalter wie in den Mockups: Bahn 50 x 30, runder weißer Knopf, an = Website-Blau.
struct BrandToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.label
            Spacer(minLength: 8)
            Capsule()
                .fill(configuration.isOn ? Theme.brand : Color(hex: 0xC9CCD6))
                .frame(width: 50, height: 30)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 24, height: 24)
                        .shadow(color: Color.black.opacity(0.25), radius: 1.5, x: 0, y: 1)
                        .padding(3)
                }
                .animation(.easeInOut(duration: 0.2), value: configuration.isOn)
        }
        .contentShape(Rectangle())
        .onTapGesture { configuration.isOn.toggle() }
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }.toggleStyle(.switch)
        }
    }
}

/// Zeile mit Schalter (nie Checkbox).
struct ToggleRow: View {
    let title: String
    var icon: String? = nil
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title).font(.system(size: 15, weight: .semibold))
            }
        }
        .toggleStyle(BrandToggleStyle())
        .padding(.horizontal, 14)
        .frame(minHeight: 48)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
    }
}

struct LabeledField: View {
    let label: String
    @Binding var text: String
    var placeholder: String = ""
    var keyboard: UIKeyboardType = .default
    var secure = false
    @State private var reveal = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label).font(.system(size: 12, weight: .semibold)).foregroundStyle(Color(hex: 0x4A4D57))
            HStack(spacing: 8) {
                Group {
                    if secure && !reveal {
                        SecureField(placeholder, text: $text)
                    } else {
                        TextField(placeholder, text: $text)
                            .keyboardType(secure ? .asciiCapable : keyboard)
                            .textInputAutocapitalization(secure ? .never : nil)
                            .autocorrectionDisabled(secure)
                    }
                }
                if secure {
                    Button { reveal.toggle() } label: {
                        Image(systemName: reveal ? "eye.slash" : "eye")
                            .font(.system(size: 17))
                            .foregroundStyle(Theme.muted)
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(reveal ? "Passwort verbergen" : "Passwort anzeigen")
                }
            }
            .font(.system(size: 16))
            .padding(.horizontal, 12)
            .frame(minHeight: 46)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.fieldLine))
        }
    }
}

struct LabeledArea: View {
    let label: String
    @Binding var text: String
    var placeholder: String = ""
    var lines: Int = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label).font(.system(size: 12, weight: .semibold)).foregroundStyle(Color(hex: 0x4A4D57))
            TextField(placeholder, text: $text, axis: .vertical)
                .lineLimit(lines...max(lines, 8))
                .font(.system(size: 16))
                .padding(12)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.fieldLine))
        }
    }
}

/// Fußzeile: links Abbrechen, rechts die Hauptaktion (Speichern steht immer unten rechts).
struct FooterBar<Left: View, Right: View>: View {
    @ViewBuilder var left: Left
    @ViewBuilder var right: Right

    var body: some View {
        HStack(spacing: 10) {
            left.frame(maxWidth: 140)
            right
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(Color.white)
        .overlay(alignment: .top) { Rectangle().fill(Color(hex: 0xECECF1)).frame(height: 1) }
    }
}

/// Umbrechende Reihe, z. B. für Namens-Bubbles.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(maxWidth: proposal.width ?? .greatestFiniteMagnitude, subviews: subviews)
        return CGSize(width: proposal.width ?? result.width, height: result.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(maxWidth: bounds.width, subviews: subviews)
        for (index, point) in result.points.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + point.x, y: bounds.minY + point.y), proposal: .unspecified)
        }
    }

    private func arrange(maxWidth: CGFloat, subviews: Subviews) -> (points: [CGPoint], width: CGFloat, height: CGFloat) {
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var width: CGFloat = 0
        var points: [CGPoint] = []
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            points.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            width = max(width, x - spacing)
        }
        return (points, width, y + rowHeight)
    }
}

struct CountPill: View {
    let text: String
    let background: Color
    var foreground: Color = .white

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(background, in: Capsule())
    }
}

/// Namens-Bubble: hellblau = Osnabrück, orange = anderer Wohnort, grau = kein Wohnort im Profil. Eigener Name mit Rahmen.
struct MemberPill: View {
    let member: Member
    var isMe = false
    var action: () -> Void = {}

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(member.name.trimmingCharacters(in: .whitespaces)).lineLimit(1).font(.system(size: 12, weight: isMe ? .bold : .medium))
                ForEach(member.roles, id: \.self) { role in
                    RoleIcon(role: role, size: 13)
                }
            }
            .foregroundStyle(member.residence == nil ? Theme.greyPillText : Color.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(member.pillColor, in: Capsule())
            .overlay {
                if isMe { Capsule().stroke(Color(hex: 0x343A40), lineWidth: 2).padding(-3) }
            }
        }
        .buttonStyle(.plain)
        .padding(isMe ? 3 : 0)
    }
}

/// Rollen-Symbol als Dashicon aus WordPress (Vorlage: Slider des Teammitglieds in Städte).
struct RoleIcon: View {
    let role: Role
    var size: CGFloat = 14

    var body: some View {
        Image(role.icon).renderingMode(.template).resizable().scaledToFit()
            .frame(width: size, height: size)
            .accessibilityLabel(role.label)
    }
}

struct RoleLegend: View {
    var body: some View {
        HStack(spacing: 12) {
            ForEach(Role.allCases, id: \.self) { role in
                HStack(spacing: 4) {
                    RoleIcon(role: role, size: 13)
                    Text(role.label)
                }
            }
        }
        .font(.system(size: 11))
        .foregroundStyle(Theme.muted)
    }
}

struct StateBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 7))
    }
}
