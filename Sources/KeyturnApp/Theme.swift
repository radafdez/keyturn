import AppKit
import SwiftUI

/// The look of the app in one place: brand colours, corner radii, spacing,
/// type and motion. Views use these tokens instead of loose numbers.
/// El aspecto de la app en un solo sitio: colores de la marca, radios,
/// espaciados, tipografía y movimiento. Las vistas usan estos tokens en lugar
/// de números sueltos.
enum Theme {
    // MARK: Colours / Colores

    /// The brand green (#48BE96): the accent for the account in use, "connected", bars and focus.
    /// El verde de la marca (#48BE96): el acento de la cuenta en uso, «conectado», barras y foco.
    static let brand = Color(hex: 0x48BE96)

    /// The green for text and small glyphs: darker on light backgrounds so it
    /// stays readable, and darker still with Increase Contrast.
    /// El verde para texto y glifos pequeños: más oscuro sobre fondo claro para
    /// que se lea, y más aún con Aumentar contraste.
    static let brandInk = Color.dynamic(light: 0x1F7F5E, dark: 0x5FD3AB, lightHighContrast: 0x14593F, darkHighContrast: 0x8AE6C5)

    static let charcoal = Color(hex: 0x303640)
    static let silver = Color(hex: 0xD9DAE0)
    static let tileTop = Color(hex: 0x2D323D)
    static let tileBottom = Color(hex: 0x272C36)

    /// The background of code blocks: dark in both appearances.
    /// El fondo de los bloques de código: oscuro en los dos modos.
    static let codeBackground = Color.dynamic(light: 0x272C36, dark: 0x1C2028, lightHighContrast: 0x15181E, darkHighContrast: 0x0E0E10)

    /// The brand gradient for bars. / El degradado de la marca para las barras.
    static let barGradient = LinearGradient(colors: [Color(hex: 0x3AA582), brand, Color(hex: 0x6FD6B2)],
                                            startPoint: .leading, endPoint: .trailing)

    /// The icon tile of the app, for backgrounds that carry the brand.
    /// El fondo del icono de la app, para los fondos que llevan la marca.
    static let tileGradient = LinearGradient(colors: [tileTop, tileBottom], startPoint: .top, endPoint: .bottom)

    /// Harmonious tones around the brand green for avatars, picked by name.
    /// Tonos armónicos con el verde de la marca para los avatares, elegidos por el nombre.
    static let avatarPalette: [Color] = [
        Color(hex: 0x48BE96), Color(hex: 0x2FA4A8), Color(hex: 0x3F8FD2), Color(hex: 0x5B7BD8),
        Color(hex: 0x8A6FD1), Color(hex: 0x6BAF5B), Color(hex: 0x2E9C7A), Color(hex: 0x4F9FB8),
    ]

    /// A colour per pane or action, like the tiles of System Settings.
    /// Un color por panel o acción, como los cuadraditos de Ajustes del Sistema.
    enum Tile {
        static let gray = Color(hex: 0x8E8E93)
        static let blue = Color(hex: 0x3F8FD2)
        static let indigo = Color(hex: 0x5B7BD8)
        static let orange = Color(hex: 0xE8963A)
        static let charcoal = Theme.charcoal
    }

    // MARK: Shape and space / Forma y espacio

    enum Radius {
        static let small: CGFloat = 8
        /// The corners the banners ask for. / Las esquinas que piden los avisos.
        static let banner: CGFloat = 10
        static let medium: CGFloat = 12
        static let large: CGFloat = 16
    }

    enum Spacing {
        /// The inset of a grouped form, for panes laid out by hand.
        /// El margen de un formulario agrupado, para los paneles hechos a mano.
        static let pane: CGFloat = 20
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 24
    }

    enum Size {
        static let menuWidth: CGFloat = 340
        static let avatar: CGFloat = 28
        static let menuTile: CGFloat = 22
        static let sidebarTile: CGFloat = 22
        static let headerTile: CGFloat = 40
        static let timelineDot: CGFloat = 26
        static let iconButton: CGFloat = 26
        static let chevron: CGFloat = 28
        static let barWidth: CGFloat = 160
        static let menuBarWidth: CGFloat = 104
        static let barHeight: CGFloat = 6
        static let aboutIcon: CGFloat = 128
        static let hairline: CGFloat = 0.5
    }

    // MARK: Type / Tipografía

    enum Typography {
        static let menuTitle = Font.system(.headline, design: .rounded)
        static let paneTitle = Font.title2.bold()
        static let sectionLabel = Font.caption.weight(.semibold)
        static let code = Font.system(.caption, design: .monospaced)
        static let ref = Font.system(.caption2, design: .monospaced)
        static let initials = Font.system(size: 11, weight: .semibold, design: .rounded)
        static let pill = Font.caption.weight(.medium)
    }

    // MARK: Motion / Movimiento

    /// The standard animation: short and snappy. / La animación estándar: corta y ágil.
    static var standard: Animation {
        if #available(macOS 14, *) { return .snappy(duration: 0.25) }
        return .spring(response: 0.3, dampingFraction: 0.85)
    }

    /// Hover fades. / Los fundidos del hover.
    static let hover = Animation.easeOut(duration: 0.15)

    /// Nothing moves with Reduce Motion. / Con Reducir movimiento no se mueve nada.
    static func motion(_ animation: Animation, reduce: Bool) -> Animation? {
        reduce ? nil : animation
    }

    // MARK: Lines / Líneas

    /// A hairline that gets firmer with Increase Contrast.
    /// Una línea fina que se marca más con Aumentar contraste.
    static func stroke(_ contrast: ColorSchemeContrast) -> Color {
        Color.primary.opacity(contrast == .increased ? 0.35 : 0.08)
    }

    /// The fill of hovered rows. / El relleno de las filas con el puntero encima.
    static func hoverFill(_ contrast: ColorSchemeContrast) -> Color {
        Color.primary.opacity(contrast == .increased ? 0.14 : 0.07)
    }

    /// The fill of soft cards. / El relleno de las tarjetas suaves.
    static func cardFill(_ contrast: ColorSchemeContrast) -> Color {
        Color.primary.opacity(contrast == .increased ? 0.08 : 0.03)
    }
}

// MARK: - Colour helpers

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }

    /// A colour that follows the appearance, also with Increase Contrast.
    /// Un color que sigue a la apariencia, también con Aumentar contraste.
    static func dynamic(light: UInt32, dark: UInt32, lightHighContrast: UInt32, darkHighContrast: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let match = appearance.bestMatch(from: [.aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua])
            let hex: UInt32
            switch match {
            case .darkAqua?: hex = dark
            case .accessibilityHighContrastAqua?: hex = lightHighContrast
            case .accessibilityHighContrastDarkAqua?: hex = darkHighContrast
            default: hex = light
            }
            return NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                           green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255,
                           alpha: 1)
        })
    }
}

// MARK: - Shared pieces / Piezas compartidas

/// The panel behind the menu: glass on macOS 26, material before, and solid
/// with Reduce Transparency. A hairline marks the edge.
/// El fondo del menú: vidrio en macOS 26, material antes, y sólido con
/// Reducir transparencia. Una línea fina marca el borde.
struct PanelBackground: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous)
        content
            .background {
                if reduceTransparency {
                    shape.fill(Color(nsColor: .windowBackgroundColor))
                } else {
                    glass(shape)
                }
            }
            .overlay(shape.strokeBorder(Theme.stroke(contrast), lineWidth: Theme.Size.hairline))
    }

    /// Liquid Glass needs the macOS 26 SDK (Swift 6.2) to build, and macOS 26
    /// to run; anything older gets the material.
    /// Liquid Glass necesita el SDK de macOS 26 (Swift 6.2) para compilar, y
    /// macOS 26 para funcionar; lo anterior se queda con el material.
    @ViewBuilder
    private func glass(_ shape: RoundedRectangle) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26, *) {
            Color.clear.glassEffect(.regular, in: shape)
        } else {
            shape.fill(.regularMaterial)
        }
        #else
        shape.fill(.regularMaterial)
        #endif
    }
}

/// A soft card: a light fill, round corners and a hairline.
/// Una tarjeta suave: relleno tenue, esquinas redondas y una línea fina.
struct CardBackground: ViewModifier {
    var radius: CGFloat = Theme.Radius.medium
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(shape.fill(Theme.cardFill(contrast)))
            .overlay(shape.strokeBorder(Theme.stroke(contrast), lineWidth: Theme.Size.hairline))
    }
}

/// A rounded fill that fades in under the pointer.
/// Un relleno redondeado que aparece con un fundido bajo el puntero.
struct HoverHighlight: ViewModifier {
    var radius: CGFloat = Theme.Radius.small
    var enabled = true
    @ViewState private var hovering = false
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Theme.hoverFill(contrast))
                    .opacity(hovering && enabled ? 1 : 0)
            )
            .onHover { inside in
                withAnimation(Theme.motion(Theme.hover, reduce: reduceMotion)) { hovering = inside }
            }
    }
}

extension View {
    /// The background of a grouped form, for panes laid out by hand, so every
    /// pane of Settings sits on the same ground.
    /// El fondo de un formulario agrupado, para los paneles hechos a mano, para
    /// que todos los paneles de Ajustes estén sobre el mismo fondo.
    func groupedPaneBackground() -> some View {
        background { Form {}.formStyle(.grouped).accessibilityHidden(true) }
    }

    func panelBackground() -> some View { modifier(PanelBackground()) }
    func card(radius: CGFloat = Theme.Radius.medium) -> some View { modifier(CardBackground(radius: radius)) }
    func hoverHighlight(radius: CGFloat = Theme.Radius.small, enabled: Bool = true) -> some View {
        modifier(HoverHighlight(radius: radius, enabled: enabled))
    }

    /// Swaps one SF Symbol for another with the symbol animation (macOS 14+).
    /// Cambia un símbolo SF por otro con la animación de símbolos (macOS 14+).
    @ViewBuilder
    func replaceSymbolTransition() -> some View {
        if #available(macOS 14, *) {
            contentTransition(.symbolEffect(.replace))
        } else {
            self
        }
    }

    /// Bounces an SF Symbol when `value` changes (macOS 14+; nothing on 13).
    /// Hace botar un símbolo SF cuando cambia `value` (macOS 14+; nada en 13).
    @ViewBuilder
    func bounceSymbol<V: Equatable>(on value: V) -> some View {
        if #available(macOS 14, *) {
            symbolEffect(.bounce, value: value)
        } else {
            self
        }
    }
}

/// An SF Symbol on a small rounded tile of colour, like System Settings.
/// Un símbolo SF sobre un cuadradito redondeado de color, como Ajustes del Sistema.
struct IconTile: View {
    let symbol: String
    let color: Color
    var size: CGFloat = Theme.Size.menuTile

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
            .fill(color.gradient)
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: size * 0.52, weight: .semibold))
                    .foregroundStyle(.white)
            )
            .accessibilityHidden(true)
    }
}

/// A round avatar with the initials of a name, in a colour that the name always gets.
/// Un avatar redondo con las iniciales de un nombre, en un color que ese nombre siempre recibe.
struct Avatar: View {
    let name: String
    var size: CGFloat = Theme.Size.avatar

    private var initials: String {
        let words = name.split(whereSeparator: { $0.isWhitespace || $0 == "-" || $0 == "_" })
        let letters = words.prefix(2).compactMap(\.first).map { String($0) }
        return (letters.isEmpty ? "?" : letters.joined()).uppercased()
    }

    /// A stable hash (FNV-1a): `hashValue` changes with every launch.
    /// Un hash estable (FNV-1a): `hashValue` cambia en cada arranque.
    private var color: Color {
        var hash: UInt32 = 2_166_136_261
        for byte in name.utf8 { hash = (hash ^ UInt32(byte)) &* 16_777_619 }
        return Theme.avatarPalette[Int(hash % UInt32(Theme.avatarPalette.count))]
    }

    var body: some View {
        Circle()
            .fill(color.gradient)
            .frame(width: size, height: size)
            .overlay(
                Text(initials)
                    .font(Theme.Typography.initials)
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.6)
            )
            .accessibilityHidden(true)
    }
}

/// A capsule of colour with an icon and a short state.
/// Una cápsula de color con un icono y un estado corto.
struct StatusPill: View {
    let text: String
    var icon: String?
    let color: Color

    var body: some View {
        HStack(spacing: Theme.Spacing.xs) {
            if let icon { Image(systemName: icon).imageScale(.small) }
            Text(text).lineLimit(1)
        }
        .font(Theme.Typography.pill)
        .foregroundStyle(color)
        .padding(.horizontal, Theme.Spacing.s)
        .padding(.vertical, Theme.Spacing.xxs)
        .background(Capsule().fill(color.opacity(0.14)))
        .overlay(Capsule().strokeBorder(color.opacity(0.25), lineWidth: Theme.Size.hairline))
    }
}

/// A monospaced value in a grey capsule: refs and times.
/// Un valor monoespaciado en una cápsula gris: refs y tiempos.
struct MonoCapsule: View {
    let text: String
    var font: Font = Theme.Typography.ref

    var body: some View {
        Text(text)
            .font(font.monospacedDigit())
            .lineLimit(1)
            .padding(.horizontal, Theme.Spacing.s - 2)
            .padding(.vertical, 1)
            .background(Capsule().fill(Color.primary.opacity(0.07)))
    }
}

/// The green "running" dot, with a soft pulse that Reduce Motion turns off.
/// El punto verde de «en marcha», con un pulso suave que Reducir movimiento apaga.
struct PulsingDot: View {
    var size: CGFloat = 7
    @ViewState private var pulsing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Circle()
            .fill(Theme.brand)
            .frame(width: size, height: size)
            .background(
                Circle()
                    .fill(Theme.brand)
                    .scaleEffect(pulsing ? 2.6 : 1)
                    .opacity(pulsing ? 0 : 0.45)
            )
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeOut(duration: 1.6).repeatForever(autoreverses: false)) { pulsing = true }
            }
            .accessibilityHidden(true)
    }
}

/// The brand symbol from the menu bar, or the app icon when there is no bundle.
/// El símbolo de la marca de la barra de menús, o el icono de la app si no hay bundle.
struct BrandMark: View {
    var size: CGFloat = 16

    var body: some View {
        Group {
            if let icon = MenuBarIcon.image {
                Image(nsImage: icon)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(Theme.brand)
            } else {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .scaledToFit()
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

#if DEBUG
/// Previews run on the demo accounts, like the screenshots, and never touch
/// the real Keychain.
/// Los previews usan las cuentas de la demo, como las capturas, y nunca tocan
/// el Llavero de verdad.
@MainActor
enum PreviewData {
    static let model: AppModel = {
        setenv("KEYTURN_DEMO", "1", 1)
        return AppModel()
    }()
}
#endif
