import AppKit
import SwiftUI
import SwitchCore

struct MenuView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var updater = Updater.shared
    @ObservedObject var clis = CLIWatch.shared
    @Environment(\.openWindow) private var openWindow

    enum Panel { case none, adding, stats }

    @ViewState private var expanded: UUID?
    @ViewState private var panel = Panel.none

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var busy: Bool { model.activity != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            VStack(spacing: Theme.Spacing.s) {
                if let problem = model.problem {
                    Banner(text: problem, tint: .red, icon: Banner.warning) { model.problem = nil }
                }
                if let lost = model.lostLogin {
                    Banner(
                        text: tr("The new login of “\(lost.name)” was replaced before it was captured. Log in with it again (“supabase login”) and press Capture.",
                                 "La sesión nueva de «\(lost.name)» se sustituyó antes de capturarla. Vuelve a iniciarla («supabase login») y pulsa Capturar."),
                        tint: .red,
                        icon: Banner.warning
                    ) { model.forgetLostLogin() }
                }
                sessionNotice
                if let version = updater.waiting {
                    Button { updater.checkForUpdates() } label: {
                        Label(tr("Version \(version) is ready to install", "La versión \(version) está lista para instalar"),
                              systemImage: "arrow.down.circle.fill")
                            .font(.callout.weight(.medium))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, Theme.Spacing.m)
                            .padding(.vertical, Theme.Spacing.s)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Theme.brandInk)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.Radius.banner, style: .continuous)
                            .fill(Theme.brand.opacity(0.12))
                    )
                    .hoverHighlight(radius: Theme.Radius.banner)
                }
            }
            .padding(.horizontal, Theme.Spacing.m)
            .padding(.bottom, Theme.Spacing.s)
            sectionDivider

            if model.accounts.isEmpty {
                Text(tr("No accounts yet. Capture the login the CLI has now, or add one with its token.",
                        "Aún no hay cuentas. Captura la sesión que el CLI tiene ahora, o añade una con su token."))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(Theme.Spacing.l)
            } else {
                VStack(spacing: Theme.Spacing.xxs) {
                    ForEach(model.accounts) { account in
                        AccountRow(
                            model: model,
                            account: account,
                            usage: model.usage.usage(of: account.id),
                            active: model.activeAccountID == account.id,
                            expanded: expanded == account.id,
                            setExpanded: { expanded = $0 ? account.id : (expanded == account.id ? nil : expanded) }
                        )
                    }
                }
                .padding(.horizontal, Theme.Spacing.s)
                .padding(.vertical, Theme.Spacing.s)
            }

            sectionDivider
            switch panel {
            case .adding:
                AddAccountForm(model: model) { panel = .none }
            case .stats:
                StatsPanel(usage: model.usage) { panel = .none }
            case .none:
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    MenuButton(title: tr("Add account with its token…", "Añadir cuenta con su token…"), icon: "plus", tint: Theme.brand) {
                        panel = .adding
                    }
                    MenuButton(title: tr("Capture the CLI's current login", "Capturar la sesión actual del CLI"), icon: "arrow.down",
                               tint: Theme.Tile.blue) {
                        model.captureCurrent()
                    }
                    if !model.accounts.isEmpty {
                        MenuButton(title: tr("Statistics", "Estadísticas"), icon: "chart.bar.fill", tint: Theme.Tile.indigo) { panel = .stats }
                    }
                }
                .padding(.horizontal, Theme.Spacing.s)
                .padding(.vertical, Theme.Spacing.s)
            }

            if clis.isOn {
                sectionDivider
                runningCLIs
            }

            sectionDivider
            footer
        }
        .frame(width: Theme.Size.menuWidth)
        .panelBackground()
        .tint(Theme.brand)
        .disabled(busy)
        .onAppear { model.refresh() }
    }

    private var sectionDivider: some View {
        Divider().padding(.horizontal, Theme.Spacing.m)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: Theme.Spacing.s + 2) {
            BrandMark(size: 22)
            VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                Text("Supabase CLI").font(Theme.Typography.menuTitle)
                sessionPill
            }
            Spacer(minLength: Theme.Spacing.s)
            if let activity = model.activity {
                Text(activity).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Button { model.checkAgain() } label: {
                RefreshGlyph(spinning: busy && !reduceMotion)
                    .frame(width: Theme.Size.iconButton, height: Theme.Size.iconButton)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .hoverHighlight(radius: Theme.Radius.small, enabled: !busy)
            .help(tr("Ask the CLI again which account it is on", "Volver a preguntar al CLI en qué cuenta está"))
            .accessibilityLabel(tr("Ask the CLI again which account it is on", "Volver a preguntar al CLI en qué cuenta está"))
        }
        .padding(.horizontal, Theme.Spacing.l)
        .padding(.top, Theme.Spacing.m + 2)
        .padding(.bottom, Theme.Spacing.m)
    }

    /// The account in use, in a green pill; grey or orange when there is none.
    /// La cuenta en uso, en una píldora verde; gris o naranja si no hay ninguna.
    private var sessionPill: some View {
        let color: Color
        let icon: String
        switch model.session {
        case .account:
            color = Theme.brandInk
            icon = "checkmark.circle.fill"
        case .none:
            color = .secondary
            icon = "circle.dashed"
        case .unregistered, .unverified:
            color = .orange
            icon = "exclamationmark.circle.fill"
        }
        return StatusPill(text: model.menuBarTitle, icon: icon, color: color)
            .animation(Theme.motion(Theme.standard, reduce: reduceMotion), value: model.menuBarTitle)
    }

    @ViewBuilder
    private var sessionNotice: some View {
        switch model.session {
        case .account:
            EmptyView()
        case .none:
            Banner(text: tr("The CLI has no login. Pick an account to start one.",
                            "El CLI no tiene ninguna sesión. Elige una cuenta para iniciarla."),
                   tint: .secondary, icon: Banner.info)
        case .unregistered:
            Banner(
                text: tr("The CLI is logged in as an account not registered here. Capture it so it is not lost: until then no agent can switch over it.",
                         "El CLI está en una cuenta que no está registrada aquí. Captúrala para no perderla: hasta entonces ningún agente puede cambiar por encima."),
                tint: .orange,
                icon: Banner.warning,
                actionTitle: tr("Capture", "Capturar")
            ) { model.captureCurrent() }
        case .unverified(let detail):
            Banner(
                text: tr("There is a login, but I could not check whose it is: \(detail)",
                         "Hay una sesión, pero no pude comprobar de quién es: \(detail)"),
                tint: .orange,
                icon: Banner.warning,
                actionTitle: tr("Retry", "Reintentar")
            ) { model.checkAgain() }
        }
    }

    /// The other CLIs running on this Mac, apart from the accounts above.
    /// Los otros CLIs que corren en este Mac, aparte de las cuentas de arriba.
    private var runningCLIs: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s - 2) {
            Text(tr("Running CLIs", "CLIs en marcha"))
                .font(Theme.Typography.sectionLabel)
                .foregroundStyle(.secondary)
            if clis.summary.running.isEmpty {
                Text(tr("None right now", "Ninguno ahora mismo"))
                    .font(.callout)
                    .foregroundStyle(.tertiary)
            } else {
                ForEach(clis.summary.running.prefix(6)) { RunningCLIRow(cli: $0, compact: true).font(.callout) }
                if clis.summary.running.count > 6 {
                    Text(tr("and \(clis.summary.running.count - 6) more", "y \(clis.summary.running.count - 6) más"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.l)
        .padding(.vertical, Theme.Spacing.m)
    }

    private var footer: some View {
        HStack(spacing: Theme.Spacing.xs) {
            Toggle(tr("Open at login", "Abrir al iniciar sesión"), isOn: Binding(
                get: { model.launchesAtLogin },
                set: { model.setLaunchAtLogin($0) }
            ))
            .toggleStyle(.checkbox)
            .font(.callout)
            Spacer()
            FooterIconButton(icon: "gearshape", help: tr("Settings… (⌘,)", "Ajustes… (⌘,)")) {
                openWindow(id: SettingsView.windowID)
                NSApp.activate(ignoringOtherApps: true)
            }
            .keyboardShortcut(",", modifiers: .command)
            FooterIconButton(icon: "power", help: tr("Quit", "Salir")) { NSApp.terminate(nil) }
        }
        .padding(.leading, Theme.Spacing.l)
        .padding(.trailing, Theme.Spacing.s + 2)
        .padding(.vertical, Theme.Spacing.s)
    }
}

/// The refresh arrow, turning while the app works.
/// La flecha de refrescar, girando mientras la app trabaja.
private struct RefreshGlyph: View {
    let spinning: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: !spinning)) { context in
            let turn = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1)
            Image(systemName: "arrow.clockwise")
                .font(.system(size: 13, weight: .medium))
                .rotationEffect(.degrees(spinning ? turn * 360 : 0))
        }
    }
}

/// An icon button for the footer, with a rounded hover.
/// Un botón de icono para el pie, con un hover redondeado.
private struct FooterIconButton: View {
    let icon: String
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .medium))
                .frame(width: Theme.Size.iconButton, height: Theme.Size.iconButton)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .hoverHighlight(radius: Theme.Radius.small)
        .help(help)
        .accessibilityLabel(help)
    }
}

// MARK: - One account

struct AccountRow: View {
    @ObservedObject var model: AppModel
    let account: Account
    let usage: AccountUsage?
    let active: Bool
    let expanded: Bool
    let setExpanded: (Bool) -> Void

    @ViewState private var hovering = false
    @ViewState private var renaming = false
    @ViewState private var newName = ""
    @ViewState private var confirmingRemoval = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast

    private var summary: String {
        if account.projects.isEmpty { return tr("no projects", "sin proyectos") }
        return account.projects.map(\.displayName).joined(separator: " · ")
    }

    private var motion: Animation? { Theme.motion(Theme.standard, reduce: reduceMotion) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                if renaming {
                    InlineNameField(
                        text: $newName,
                        placeholder: tr("Account name", "Nombre de la cuenta"),
                        save: saveName,
                        cancel: { renaming = false }
                    )
                    .padding(.leading, Theme.Spacing.s)
                    .padding(.trailing, Theme.Spacing.xs)
                    .padding(.vertical, Theme.Spacing.s - 2)
                } else {
                    switchButton
                }

                Button {
                    withAnimation(motion) { setExpanded(!expanded) }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                        .animation(motion, value: expanded)
                        .frame(width: Theme.Size.chevron, height: Theme.Size.chevron)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .padding(.trailing, Theme.Spacing.xs)
                .help(tr("Show its projects", "Ver sus proyectos"))
                .accessibilityLabel(tr("Show its projects", "Ver sus proyectos"))
            }
            .contextMenu { contextMenu }

            if expanded {
                details
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(cardShape.fill(cardFill))
        .overlay(cardShape.strokeBorder(active ? Theme.brand.opacity(contrast == .increased ? 0.7 : 0.35) : Color.clear,
                                        lineWidth: active ? 1 : 0))
        .onHover { inside in
            withAnimation(Theme.motion(Theme.hover, reduce: reduceMotion)) { hovering = inside }
        }
        .onChange(of: active) { nowActive in
            // A quiet tap on the trackpad when this account takes over.
            // Un toque discreto en el trackpad cuando esta cuenta pasa a estar en uso.
            if nowActive { NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now) }
        }
    }

    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Theme.Radius.medium - 2, style: .continuous)
    }

    /// Green-tinted when in use; a soft grey under the pointer; clear otherwise.
    /// Tintado de verde si está en uso; gris suave bajo el puntero; transparente si no.
    private var cardFill: Color {
        let hovered = hovering && !renaming
        if active { return Theme.brand.opacity(hovered ? 0.16 : (contrast == .increased ? 0.16 : 0.10)) }
        return hovered || expanded ? Theme.hoverFill(contrast) : .clear
    }

    private var switchButton: some View {
        Button {
            if !active { model.activate(account.id) }
        } label: {
            HStack(spacing: Theme.Spacing.s + 2) {
                Avatar(name: account.name)
                    .overlay(alignment: .bottomTrailing) {
                        if active {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 12, weight: .bold))
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.white, Theme.brand)
                                .background(Circle().fill(Color(nsColor: .windowBackgroundColor)).padding(1))
                                .offset(x: 3, y: 3)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .bounceSymbol(on: active)
                    .animation(motion, value: active)
                VStack(alignment: .leading, spacing: 1) {
                    Text(account.name)
                        .fontWeight(active ? .semibold : .regular)
                        .lineLimit(1)
                    Text(active ? tr("in use · \(summary)", "en uso · \(summary)") : summary)
                        .font(.caption)
                        .foregroundStyle(active ? AnyShapeStyle(Theme.brandInk) : AnyShapeStyle(.secondary))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.leading, Theme.Spacing.s)
            .padding(.vertical, Theme.Spacing.s - 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(active
              ? tr("The CLI is already on this account. Right-click for more.", "El CLI ya está en esta cuenta. Clic derecho para más.")
              : tr("Switch the CLI to this account. Right-click for more.", "Cambiar el CLI a esta cuenta. Clic derecho para más."))
    }

    @ViewBuilder
    private var contextMenu: some View {
        Button(tr("Switch to this account", "Cambiar a esta cuenta")) { model.activate(account.id) }
            .disabled(active)
        Button(tr("Rename…", "Renombrar…"), action: startRenaming)
        Button(expanded ? tr("Hide projects", "Ocultar proyectos") : tr("Show projects", "Ver proyectos")) {
            setExpanded(!expanded)
        }
        Button(tr("Read projects again", "Releer proyectos")) { model.refreshProjects(account.id) }
        Divider()
        Button(tr("Remove…", "Quitar…")) {
            setExpanded(true)
            confirmingRemoval = true
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            ForEach(account.projects) { project in
                ProjectRow(model: model, accountID: account.id, project: project)
            }

            if let line = usageLine {
                Text(line).font(.caption).foregroundStyle(.secondary)
            }

            if confirmingRemoval {
                VStack(alignment: .leading, spacing: Theme.Spacing.s - 2) {
                    Text(tr("Remove “\(account.name)”? Its token is deleted from the Keychain. The CLI stays as it is.",
                            "¿Quitar «\(account.name)»? Su token se borra del Llavero. El CLI se queda como está."))
                        .font(.caption)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack {
                        Button(tr("Remove", "Quitar"), role: .destructive) { model.remove(account.id) }
                        Button(tr("Cancel", "Cancelar")) { confirmingRemoval = false }
                    }
                }
            } else {
                HStack(spacing: Theme.Spacing.m) {
                    Button(tr("Rename", "Renombrar"), action: startRenaming)
                    Button(tr("Read projects again", "Releer proyectos")) { model.refreshProjects(account.id) }
                    Button(tr("Remove", "Quitar")) { confirmingRemoval = true }
                }
                .buttonStyle(.link)
                .font(.caption)
            }
        }
        .padding(.leading, Theme.Spacing.s + Theme.Size.avatar + Theme.Spacing.s + 2)
        .padding(.trailing, Theme.Spacing.m)
        .padding(.bottom, Theme.Spacing.m)
    }

    private var usageLine: String? {
        guard let usage, usage.switches + usage.runs > 0 else { return nil }
        let last = usage.lastUsed.map { relativeTime($0) } ?? ""
        return switchesCount(usage.switches) + " · " + tr("last \(last)", "último \(last)")
    }

    private func startRenaming() {
        newName = account.name
        renaming = true
    }

    private func saveName() {
        let trimmed = newName.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty, trimmed != account.name { model.rename(account.id, to: trimmed) }
        renaming = false
    }
}

// MARK: - One project

struct ProjectRow: View {
    @ObservedObject var model: AppModel
    let accountID: UUID
    let project: Project

    @ViewState private var renaming = false
    @ViewState private var alias = ""
    @ViewState private var copied = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if renaming {
            InlineNameField(
                text: $alias,
                placeholder: project.name,
                save: {
                    model.renameProject(project.ref, in: accountID, to: alias)
                    renaming = false
                },
                cancel: { renaming = false }
            )
        } else {
            HStack(spacing: Theme.Spacing.xs) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    Text(project.displayName)
                        .font(.callout)
                        .lineLimit(1)
                        .help(project.alias == nil ? "" : tr("In Supabase: \(project.name)", "En Supabase: \(project.name)"))
                    HStack(spacing: Theme.Spacing.xs) {
                        MonoCapsule(text: project.ref)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                        Text(project.region)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                Button {
                    alias = project.alias ?? ""
                    renaming = true
                } label: {
                    Image(systemName: "pencil")
                        .frame(width: Theme.Size.iconButton - 4, height: Theme.Size.iconButton - 4)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .hoverHighlight(radius: Theme.Radius.small - 2)
                .help(tr("Give this project a local name", "Dar a este proyecto un nombre local"))
                .accessibilityLabel(tr("Give this project a local name", "Dar a este proyecto un nombre local"))
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(project.ref, forType: .string)
                    withAnimation(Theme.motion(Theme.standard, reduce: reduceMotion)) { copied = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        withAnimation(Theme.motion(Theme.standard, reduce: reduceMotion)) { copied = false }
                    }
                } label: {
                    Image(systemName: copied ? "checkmark.circle.fill" : "doc.on.doc")
                        .foregroundStyle(copied ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.secondary))
                        .replaceSymbolTransition()
                        .frame(width: Theme.Size.iconButton - 4, height: Theme.Size.iconButton - 4)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .hoverHighlight(radius: Theme.Radius.small - 2)
                .help(copied ? tr("Copied", "Copiado") : tr("Copy the ref", "Copiar el ref"))
                .accessibilityLabel(copied ? tr("Copied", "Copiado") : tr("Copy the ref", "Copiar el ref"))
            }
        }
    }
}

// MARK: - Statistics

private struct StatsPanel: View {
    let usage: UsageSummary
    let close: () -> Void

    private var top: Int { max(usage.accounts.map(\.switches).max() ?? 0, 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack(spacing: Theme.Spacing.s) {
                IconTile(symbol: "chart.bar.fill", color: Theme.Tile.indigo)
                Text(tr("Statistics", "Estadísticas")).font(Theme.Typography.menuTitle)
                Spacer()
                CloseButton(action: close)
            }

            if usage.totalSwitches + usage.totalRuns == 0 {
                markdown(tr("Nothing counted yet. Switches and `keyturn run` commands are counted from version 1.1 on.",
                        "Aún no hay nada contado. Los cambios y las órdenes `keyturn run` se cuentan desde la versión 1.1."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(totals).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                ForEach(usage.accounts) { item in
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        HStack(spacing: Theme.Spacing.s) {
                            Avatar(name: item.account.name, size: 18)
                            Text(item.account.name).font(.callout).lineLimit(1)
                            Spacer(minLength: Theme.Spacing.xs)
                            Bar(fraction: Double(item.switches) / Double(top))
                            Text("\(item.switches)")
                                .font(.callout.monospacedDigit().weight(.medium))
                                .frame(minWidth: Theme.Spacing.xl, alignment: .trailing)
                        }
                        Text(detail(item))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .padding(.leading, 18 + Theme.Spacing.s)
                    }
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.l)
        .padding(.vertical, Theme.Spacing.m)
    }

    private var totals: String {
        let since = usage.since.map { relativeTime($0) } ?? ""
        return [switchesCount(usage.totalSwitches), runsCount(usage.totalRuns), tr("counted since \(since)", "contados desde \(since)")]
            .joined(separator: " · ")
    }

    private func detail(_ item: AccountUsage) -> String {
        let last = item.lastUsed.map { relativeTime($0) } ?? tr("never", "nunca")
        return [tr("\(item.switchesThisWeek) this week", "\(item.switchesThisWeek) esta semana"), runsCount(item.runs),
                tr("last \(last)", "último \(last)")].joined(separator: " · ")
    }

    private struct Bar: View {
        let fraction: Double
        private let width = Theme.Size.menuBarWidth

        var body: some View {
            GrowingBar(fraction: fraction, width: width)
        }
    }
}

// MARK: - Adding an account

struct AddAccountForm: View {
    @ObservedObject var model: AppModel
    let close: () -> Void

    @ViewState private var token = ""
    @ViewState private var name = ""

    private static let tokensPage = URL(string: "https://supabase.com/dashboard/account/tokens")!

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            HStack(spacing: Theme.Spacing.s) {
                IconTile(symbol: "plus", color: Theme.brand)
                Text(tr("Add account", "Añadir cuenta")).font(Theme.Typography.menuTitle)
            }
            Text(tr("Create an access token in the Supabase dashboard with that account and paste it here. It is kept only in the Keychain.",
                    "Crea un token de acceso en el panel de Supabase con esa cuenta y pégalo aquí. Se guarda solo en el Llavero."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                SecureField("sbp_…", text: $token)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(submit)
                // Reads the clipboard directly, so pasting does not depend on ⌘V.
                // Lee el portapapeles directamente: pegar no depende de ⌘V.
                Button(tr("Paste", "Pegar")) {
                    token = NSPasteboard.general.string(forType: .string)?
                        .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                }
            }
            TextField(tr("Name (optional: the organization's is used)", "Nombre (opcional: se usa el de la organización)"), text: $name)
                .textFieldStyle(.roundedBorder)
                .onSubmit(submit)

            HStack {
                Button(tr("Open the tokens page", "Abrir la página de tokens")) { NSWorkspace.shared.open(Self.tokensPage) }
                    .buttonStyle(.link)
                    .font(.caption)
                Spacer()
                Button(tr("Cancel", "Cancelar"), action: close)
                Button(tr("Add", "Añadir"), action: submit)
                    .keyboardShortcut(.defaultAction)
                    .disabled(token.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.top, Theme.Spacing.xs)
        }
        .padding(.horizontal, Theme.Spacing.l)
        .padding(.vertical, Theme.Spacing.m)
    }

    private func submit() {
        guard !token.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        model.add(token: token, name: name) {
            token = ""
            close()
        }
    }
}

// MARK: - Small pieces

/// "1 switch", "3 switches" / «1 cambio», «3 cambios».
func switchesCount(_ count: Int) -> String {
    count == 1 ? tr("1 switch", "1 cambio") : tr("\(count) switches", "\(count) cambios")
}

/// "1 run", "3 runs" / «1 orden», «3 órdenes».
func runsCount(_ count: Int) -> String {
    count == 1 ? tr("1 run", "1 orden") : tr("\(count) runs", "\(count) órdenes")
}

/// A text field with Save and Cancel that takes the keyboard as soon as it
/// appears: Return saves, Escape cancels.
/// Un campo con Guardar y Cancelar que coge el teclado nada más aparecer:
/// Intro guarda, Escape cancela.
struct InlineNameField: View {
    @Binding var text: String
    let placeholder: String
    let save: () -> Void
    let cancel: () -> Void

    @ViewFocus private var focused: Bool

    var body: some View {
        HStack(spacing: Theme.Spacing.s - 2) {
            TextField(placeholder, text: $text)
                .textFieldStyle(.roundedBorder)
                .focused($focused)
                .onSubmit(save)
                .onExitCommand(perform: cancel)
            Button(tr("Save", "Guardar"), action: save)
                .controlSize(.small)
            Button(action: cancel) { Image(systemName: "xmark") }
                .buttonStyle(.borderless)
                .help(tr("Cancel", "Cancelar"))
                .accessibilityLabel(tr("Cancel", "Cancelar"))
        }
        .onAppear {
            // The panel has to be key before the field can take the focus.
            // El panel tiene que ser la ventana activa antes de que el campo coja el foco.
            NSApp.activate(ignoringOtherApps: true)
            DispatchQueue.main.async { focused = true }
        }
    }
}

private struct MenuButton: View {
    let title: String
    let icon: String
    var tint: Color = Theme.brand
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.s + 2) {
                IconTile(symbol: icon, color: tint)
                Text(title)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Theme.Spacing.s)
            .padding(.vertical, Theme.Spacing.xs + 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .hoverHighlight(radius: Theme.Radius.small)
    }
}

/// A small round close button. / Un botón pequeño y redondo para cerrar.
private struct CloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 10, weight: .bold))
                .frame(width: 20, height: 20)
                .background(Circle().fill(Color.primary.opacity(0.08)))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .help(tr("Close", "Cerrar"))
        .accessibilityLabel(tr("Close", "Cerrar"))
    }
}

/// A capsule bar in the brand gradient that grows in when it appears.
/// Una barra en cápsula con el degradado de la marca que crece al aparecer.
struct GrowingBar: View {
    let fraction: Double
    var width: CGFloat = Theme.Size.barWidth

    @ViewState private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var filled: CGFloat {
        let fraction = shown || reduceMotion ? fraction : 0
        return max(width * fraction, fraction > 0 ? Theme.Size.barHeight : 0)
    }

    var body: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Color.primary.opacity(0.08))
            Capsule().fill(Theme.barGradient).frame(width: filled)
        }
        .frame(width: width, height: Theme.Size.barHeight)
        .onAppear {
            withAnimation(Theme.motion(.spring(response: 0.6, dampingFraction: 0.8).delay(0.05), reduce: reduceMotion)) { shown = true }
        }
        .accessibilityHidden(true)
    }
}

private struct Banner: View {
    static let warning = "exclamationmark.triangle.fill"
    static let info = "info.circle.fill"

    let text: String
    let tint: Color
    let icon: String
    var actionTitle: String?
    var action: (() -> Void)?

    @Environment(\.colorSchemeContrast) private var contrast

    init(text: String, tint: Color, icon: String, actionTitle: String? = nil, action: (() -> Void)? = nil) {
        self.text = text
        self.tint = tint
        self.icon = icon
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.banner, style: .continuous)
        HStack(alignment: .top, spacing: Theme.Spacing.s) {
            Image(systemName: icon)
                .foregroundStyle(tint)
                .font(.callout)
                .accessibilityHidden(true)
            Text(text)
                .font(.caption)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            Spacer(minLength: 0)
            if let action {
                if let actionTitle {
                    Button(actionTitle, action: action).controlSize(.small)
                } else {
                    Button(action: action) {
                        Image(systemName: "xmark")
                            .font(.system(size: 9, weight: .bold))
                            .frame(width: 16, height: 16)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .help(tr("Close", "Cerrar"))
                    .accessibilityLabel(tr("Close", "Cerrar"))
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.m - 2)
        .padding(.vertical, Theme.Spacing.s + 1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(shape.fill(tint.opacity(contrast == .increased ? 0.2 : 0.12)))
        .overlay(shape.strokeBorder(tint.opacity(contrast == .increased ? 0.6 : 0.3), lineWidth: Theme.Size.hairline))
    }
}

#if DEBUG
struct MenuView_Previews: PreviewProvider {
    static var previews: some View {
        MenuView(model: PreviewData.model)
            .preferredColorScheme(.light)
            .previewDisplayName("Menu · Light")
        MenuView(model: PreviewData.model)
            .preferredColorScheme(.dark)
            .previewDisplayName("Menu · Dark")
    }
}
#endif
