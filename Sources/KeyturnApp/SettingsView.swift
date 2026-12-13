import AppKit
import Charts
import SwiftUI
import SwitchCore

/// The settings window: a sidebar of panes, the way macOS apps lay them out.
/// La ventana de ajustes: una barra lateral de paneles, como las apps de macOS.
struct SettingsView: View {
    static let windowID = "settings"

    @ObservedObject var model: AppModel
    @ViewState private var pane: Pane?

    init(model: AppModel, pane: Pane = .general) {
        self.model = model
        _pane = ViewState(initialValue: pane)
    }

    enum Pane: String, CaseIterable, Identifiable {
        case general, accounts, agents, clis, activity, statistics, about
        var id: String { rawValue }

        var title: String {
            switch self {
            case .general: return tr("General", "General")
            case .accounts: return tr("Accounts", "Cuentas")
            case .agents: return tr("AI agents", "Agentes de IA")
            case .clis: return tr("Running CLIs", "CLIs en marcha")
            case .activity: return tr("Activity", "Actividad")
            case .statistics: return tr("Statistics", "Estadísticas")
            case .about: return tr("About", "Acerca de")
            }
        }

        var icon: String {
            switch self {
            case .general: return "gearshape.fill"
            case .accounts: return "person.2.fill"
            case .agents: return "sparkles"
            case .clis: return "terminal.fill"
            case .activity: return "clock.arrow.circlepath"
            case .statistics: return "chart.bar.fill"
            case .about: return "info.circle.fill"
            }
        }

        /// The tile colour, as in System Settings. / El color del cuadradito, como en Ajustes del Sistema.
        var color: Color {
            switch self {
            case .general: return Theme.Tile.gray
            case .accounts, .agents: return Theme.brand
            case .clis: return Theme.Tile.charcoal
            case .activity: return Theme.Tile.blue
            case .statistics: return Theme.Tile.orange
            case .about: return Theme.Tile.indigo
            }
        }
    }

    var body: some View {
        NavigationSplitView {
            List(Pane.allCases, selection: $pane) { pane in
                NavigationLink(value: pane) {
                    Label {
                        Text(pane.title)
                    } icon: {
                        IconTile(symbol: pane.icon, color: pane.color, size: Theme.Size.sidebarTile)
                    }
                }
                .padding(.vertical, Theme.Spacing.xxs)
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 190, max: 230)
        } detail: {
            Group {
                switch pane ?? .general {
                case .general: GeneralPane(model: model)
                case .accounts: AccountsPane(model: model)
                case .agents: AgentsPane(model: model)
                case .clis: CLIsPane()
                case .activity: ActivityPane(model: model)
                case .statistics: StatisticsPane(model: model)
                case .about: AboutPane()
                }
            }
            .navigationTitle((pane ?? .general).title)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .frame(minWidth: 680, minHeight: 480)
        .tint(Theme.brand)
        .onAppear { model.refresh() }
    }
}

/// The top of each pane: its tile, big, and its title.
/// La parte de arriba de cada panel: su cuadradito, en grande, y su título.
struct PaneHeader: View {
    let pane: SettingsView.Pane
    var detail: String?

    var body: some View {
        HStack(alignment: .center, spacing: Theme.Spacing.m) {
            IconTile(symbol: pane.icon, color: pane.color, size: Theme.Size.headerTile)
                .shadow(color: pane.color.opacity(0.3), radius: 4, y: 2)
            VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                Text(pane.title)
                    .font(Theme.Typography.paneTitle)
                    .foregroundStyle(.primary)
                if let detail {
                    Text(detail)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
        .textCase(nil)
        .padding(.bottom, Theme.Spacing.xs)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - General

private struct GeneralPane: View {
    @ObservedObject var model: AppModel
    @ObservedObject var updater = Updater.shared

    var body: some View {
        Form {
            Section {
            } header: {
                PaneHeader(pane: .general)
            }

            Section {
                Picker(tr("Language", "Idioma"), selection: Binding(
                    get: { model.language },
                    set: { model.setLanguage($0) }
                )) {
                    ForEach(AppModel.LanguageChoice.allCases) { Text($0.title).tag($0) }
                }
                Toggle(tr("Open at login", "Abrir al iniciar sesión"), isOn: Binding(
                    get: { model.launchesAtLogin },
                    set: { model.setLaunchAtLogin($0) }
                ))
            }

            if updater.channel == .sparkle {
                Section(tr("Updates", "Actualizaciones")) {
                    Toggle(tr("Check for updates automatically", "Buscar actualizaciones automáticamente"), isOn: Binding(
                        get: { updater.checksAutomatically },
                        set: { updater.setChecksAutomatically($0) }
                    ))
                    LabeledContent(tr("Version \(switchVersion)", "Versión \(switchVersion)")) {
                        Button(tr("Check Now", "Buscar ahora")) { updater.checkForUpdates() }
                            .disabled(!updater.canCheck)
                    }
                    Text(tr("A check only asks GitHub for the list of versions. It sends nothing about you or this Mac.",
                            "Una comprobación solo pide a GitHub la lista de versiones. No envía nada sobre ti ni sobre este Mac."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                LabeledContent(tr("Accounts and history", "Cuentas e historial")) {
                    Button(tr("Show in Finder", "Mostrar en el Finder")) { model.showStateFile() }
                }
                Text(tr("Names, projects and the history live in that file. The tokens do not: they are only in the Keychain.",
                        "Los nombres, los proyectos y el historial viven en ese fichero. Los tokens no: están solo en el Llavero."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section(tr("In a terminal", "En una terminal")) {
                CopyField(text: tr("keyturn use <project>", "keyturn use <proyecto>"))
                markdown(tr("`keyturn` does the same switch from the shell: `status`, `list`, `use`, `run` and `mcp`. `keyturn clis` lists the CLIs running now.",
                            "`keyturn` hace el mismo cambio desde el shell: `status`, `list`, `use`, `run` y `mcp`. `keyturn clis` lista los CLIs en marcha."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Accounts

private struct AccountsPane: View {
    @ObservedObject var model: AppModel
    @ViewState private var expanded: UUID?
    @ViewState private var adding = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                PaneHeader(pane: .accounts)
                    .padding(.horizontal, Theme.Spacing.m - 2)

                if let problem = model.problem {
                    Label {
                        Text(problem)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                    }
                    .font(.callout)
                    .foregroundStyle(.red)
                    .padding(Theme.Spacing.m)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.banner, style: .continuous).fill(Color.red.opacity(0.1)))
                }

                Card {
                    if model.accounts.isEmpty {
                        Text(tr("No accounts yet.", "Aún no hay cuentas."))
                            .foregroundStyle(.secondary)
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
                        .padding(Theme.Spacing.s - 2)
                    }
                }

                if adding {
                    Card { AddAccountForm(model: model) { adding = false } }
                } else {
                    HStack(spacing: Theme.Spacing.s) {
                        Button(tr("Add account with its token…", "Añadir cuenta con su token…")) { adding = true }
                        Button(tr("Capture the CLI's current login", "Capturar la sesión actual del CLI")) { model.captureCurrent() }
                        Spacer()
                        if let activity = model.activity {
                            ProgressView().controlSize(.small)
                            Text(activity).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(Theme.Spacing.pane)
            .disabled(model.activity != nil)
        }
        .groupedPaneBackground()
    }
}

// MARK: - AI agents

private struct AgentsPane: View {
    @ObservedObject var model: AppModel
    /// Bumped by "Check Again", so the notice reads the mark afresh.
    /// Sube con «Comprobar de nuevo», para que el aviso vuelva a leer la marca.
    @ViewState private var recheck = 0

    var body: some View {
        Form {
            Section {
            } header: {
                PaneHeader(pane: .agents)
            }

            if recheck >= 0, Quarantine.blocksCommandLine(bundle: Bundle.main.bundleURL) {
                Section {
                    Label(tr("macOS is blocking keyturn", "macOS está bloqueando keyturn"), systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .font(.headline)
                    Text(tr("Homebrew installed the app quarantined, and macOS stops the command, and the agents with it, until the mark is gone. The app cannot remove it itself. Run this in Terminal:",
                            "Homebrew instaló la app en cuarentena, y macOS para la orden, y con ella a los agentes, hasta que se quite la marca. La app no puede quitársela sola. Ejecuta esto en Terminal:"))
                        .fixedSize(horizontal: false, vertical: true)
                    CopyField(text: Quarantine.releaseCommand(bundle: Bundle.main.bundleURL))
                    Button(tr("Check Again", "Comprobar de nuevo")) { recheck += 1 }
                }
            }

            Section {
                Toggle(isOn: Binding(get: { model.agentsCanSwitch }, set: { model.setAgentsCanSwitch($0) })) {
                    Text(tr("Let AI agents switch the account", "Dejar que los agentes de IA cambien la cuenta"))
                    Text(tr("Off, they can still see which account is in use, and they are told to ask you.",
                            "Si está apagado, pueden ver qué cuenta está en uso, y se les dice que te lo pidan."))
                }
                Toggle(isOn: Binding(get: { model.notifiesAgentSwitches }, set: { model.setNotifiesAgentSwitches($0) })) {
                    Text(tr("Tell me when an agent switches", "Avisarme cuando un agente cambie"))
                    Text(tr("A macOS notification with the agent and the account. Every switch is in Activity either way.",
                            "Un aviso de macOS con el agente y la cuenta. Todos los cambios quedan en Actividad igualmente."))
                }
            } footer: {
                markdown(tr("Agents talk to `keyturn mcp` (Model Context Protocol). They can list your accounts and projects and switch the CLI. They never see a token.",
                        "Los agentes hablan con `keyturn mcp` (Model Context Protocol). Pueden ver tus cuentas y proyectos y cambiar el CLI. Nunca ven un token."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Section(tr("Connect", "Conectar")) {
                ForEach(AgentClient.all) { client in
                    AgentRow(model: model, client: client)
                }
            }

            Section {
                CopyField(text: AgentClient.jsonConfiguration(keyturn: model.keyturnPath), lines: 8)
            } header: {
                Text(tr("Claude Desktop, Cursor, Windsurf and others", "Claude Desktop, Cursor, Windsurf y otros"))
            } footer: {
                Text(tr("Add this to the tool's MCP configuration file and restart it.",
                        "Añade esto al fichero de configuración MCP de la herramienta y reiníciala."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .formStyle(.grouped)
        .onAppear { model.checkAgents() }
    }
}

private struct AgentRow: View {
    @ObservedObject var model: AppModel
    let client: AgentClient

    private var status: AppModel.AgentStatus { model.agents[client.id] ?? .checking }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            HStack(spacing: Theme.Spacing.m - 2) {
                Avatar(name: client.title)
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text(client.title).fontWeight(.medium)
                    statusLine
                }
                Spacer()
                actions
            }
            if case .failed(_, let detail) = status {
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if case .missing = status {
                EmptyView()
            } else {
                CopyField(text: client.commandLine(keyturn: model.keyturnPath))
            }
        }
        .padding(.vertical, Theme.Spacing.xs)
    }

    @ViewBuilder
    private var statusLine: some View {
        switch status {
        case .checking:
            StatusPill(text: tr("Looking…", "Buscando…"), icon: "magnifyingglass", color: .secondary)
        case .missing:
            StatusPill(text: tr("Not found on this Mac", "No está en este Mac"), icon: "minus.circle", color: .secondary)
        case .disconnected:
            StatusPill(text: tr("Installed, not connected", "Instalado, sin conectar"), icon: "circle.dashed", color: Theme.Tile.blue)
        case .connected:
            StatusPill(text: tr("Connected", "Conectado"), icon: "checkmark.circle.fill", color: Theme.brandInk)
        case .working:
            StatusPill(text: tr("Working…", "Trabajando…"), icon: "ellipsis.circle", color: .secondary)
        case .failed:
            StatusPill(text: tr("It did not work", "No funcionó"), icon: "xmark.octagon.fill", color: .red)
        }
    }

    @ViewBuilder
    private var actions: some View {
        switch status {
        case .checking, .working:
            ProgressView().controlSize(.small)
        case .missing:
            Button(tr("Look again", "Volver a buscar")) { model.checkAgents() }
        case .connected:
            Button(tr("Disconnect", "Desconectar")) { model.disconnect(client) }
        case .disconnected, .failed:
            Button(tr("Connect", "Conectar")) { model.connect(client) }
                .disabled(status.executable == nil)
        }
    }
}

// MARK: - Activity

private struct ActivityPane: View {
    @ObservedObject var model: AppModel

    /// The events of one day, newest first. / Los eventos de un día, del más nuevo al más viejo.
    private struct Day: Identifiable {
        let start: Date
        var events: [(offset: Int, element: UsageEvent)]
        var id: Date { start }
    }

    private var days: [Day] {
        var days: [Day] = []
        for item in model.usage.recent.enumerated() {
            let start = Calendar.current.startOfDay(for: item.element.date)
            if days.last?.start == start {
                days[days.count - 1].events.append(item)
            } else {
                days.append(Day(start: start, events: [item]))
            }
        }
        return days
    }

    var body: some View {
        if model.usage.recent.isEmpty {
            VStack(spacing: Theme.Spacing.l) {
                PaneHeader(pane: .activity)
                Spacer()
                Image(systemName: "clock").font(.largeTitle).foregroundStyle(.tertiary)
                Text(tr("Nothing yet. Every switch shows up here, with who asked for it.",
                        "Aún nada. Cada cambio aparece aquí, con quién lo pidió."))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Spacer()
            }
            .padding(Theme.Spacing.pane)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .groupedPaneBackground()
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                    PaneHeader(pane: .activity)
                        .padding(.horizontal, Theme.Spacing.m - 2)
                    ForEach(days) { day in
                        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                            Text(day.start.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(AppLanguage.current.locale)))
                                .font(Theme.Typography.sectionLabel)
                                .foregroundStyle(.secondary)
                                .padding(.leading, Theme.Spacing.m - 2)
                            VStack(spacing: 0) {
                                ForEach(day.events, id: \.offset) { item in
                                    row(item.element,
                                        first: item.offset == day.events.first?.offset,
                                        last: item.offset == day.events.last?.offset)
                                }
                            }
                            .padding(.horizontal, Theme.Spacing.m)
                            .card()
                        }
                    }
                }
                .padding(Theme.Spacing.pane)
            }
            .groupedPaneBackground()
        }
    }

    /// One event on the timeline: a tinted circle by who asked, joined to its neighbours.
    /// Un evento en la línea de tiempo: un círculo tintado según quién lo pidió, unido a sus vecinos.
    private func row(_ event: UsageEvent, first: Bool, last: Bool) -> some View {
        HStack(spacing: Theme.Spacing.m) {
            ZStack {
                VStack(spacing: 0) {
                    Rectangle().fill(first ? Color.clear : Color.primary.opacity(0.12)).frame(width: 1.5)
                    Rectangle().fill(last ? Color.clear : Color.primary.opacity(0.12)).frame(width: 1.5)
                }
                Image(systemName: icon(event))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(tint(event))
                    .frame(width: Theme.Size.timelineDot, height: Theme.Size.timelineDot)
                    .background(Circle().fill(tint(event).opacity(0.15)))
                    .background(Circle().fill(Color(nsColor: .windowBackgroundColor)))
            }
            .frame(width: Theme.Size.timelineDot)
            .accessibilityHidden(true)
            markdown(sentence(event))
                .padding(.vertical, Theme.Spacing.s + 2)
            Spacer()
            Text(relativeTime(event.date))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .help(event.date.formatted(.dateTime.locale(AppLanguage.current.locale)))
        }
    }

    private func tint(_ event: UsageEvent) -> Color {
        switch event.source {
        case .agent: return Theme.brandInk
        case .terminal: return Theme.Tile.indigo
        case .menu: return Theme.Tile.blue
        case nil: return .secondary
        }
    }

    private func icon(_ event: UsageEvent) -> String {
        switch event.source {
        case .agent: return "sparkles"
        case .terminal: return "terminal"
        case .menu: return "menubar.rectangle"
        case nil: return "circle.dashed"
        }
    }

    private func sentence(_ event: UsageEvent) -> String {
        let account = model.accountName(event.accountID)
        switch (event.kind, event.source) {
        case (.ran, _):
            return tr("`keyturn run` with “\(account)”", "`keyturn run` con «\(account)»")
        case (.switched, .agent):
            let who = clientTitle(event.client)
            return tr("\(who) switched to “\(account)”", "\(who) cambió a «\(account)»")
        case (.switched, .terminal):
            return tr("Switched to “\(account)” from a terminal", "Cambio a «\(account)» desde una terminal")
        case (.switched, .menu):
            return tr("Switched to “\(account)” from the menu", "Cambio a «\(account)» desde el menú")
        case (.switched, nil):
            return tr("Switched to “\(account)”", "Cambio a «\(account)»")
        }
    }
}

// MARK: - Statistics

private struct StatisticsPane: View {
    @ObservedObject var model: AppModel

    private var usage: UsageSummary { model.usage }

    var body: some View {
        Form {
            Section {
            } header: {
                PaneHeader(pane: .statistics)
            }

            if usage.totalSwitches + usage.totalRuns == 0 {
                Text(tr("Nothing counted yet.", "Aún no hay nada contado.")).foregroundStyle(.secondary)
            } else {
                Section {
                    LabeledContent(tr("Switches", "Cambios")) {
                        Text("\(usage.totalSwitches)").monospacedDigit()
                    }
                    LabeledContent(tr("keyturn run commands", "Órdenes keyturn run")) {
                        Text("\(usage.totalRuns)").monospacedDigit()
                    }
                    if let since = usage.since {
                        LabeledContent(tr("Counted since", "Contado desde"),
                                       value: since.formatted(.dateTime.year().month().day().locale(AppLanguage.current.locale)))
                    }
                }

                Section(tr("By account", "Por cuenta")) {
                    CountChart(category: tr("By account", "Por cuenta"), rows: usage.accounts.map { item in
                        CountChart.Row(id: item.id.uuidString, title: item.account.name, count: item.switches,
                                       detail: tr("\(item.switchesThisWeek) this week", "\(item.switchesThisWeek) esta semana")
                                           + " · " + runsCount(item.runs))
                    })
                }

                Section(tr("Who switched", "Quién cambió")) {
                    let sources: [(String, Int)] = [
                        (tr("You, from the menu", "Tú, desde el menú"), usage.switchesBySource[.menu] ?? 0),
                        (tr("A terminal", "Una terminal"), usage.switchesBySource[.terminal] ?? 0),
                        (tr("AI agents", "Agentes de IA"), usage.switchesBySource[.agent] ?? 0),
                        (tr("Before 1.2 (not recorded)", "Antes de la 1.2 (sin registrar)"), usage.switchesBySource[nil] ?? 0),
                    ].filter { $0.1 > 0 }
                    CountChart(category: tr("Who switched", "Quién cambió"),
                               rows: sources.map { CountChart.Row(id: $0.0, title: $0.0, count: $0.1) })
                }

                if !usage.agentClients.isEmpty {
                    Section(tr("By agent", "Por agente")) {
                        CountChart(category: tr("By agent", "Por agente"), rows: usage.agentClients.map {
                            CountChart.Row(id: $0.client, title: clientTitle($0.client), count: $0.switches)
                        })
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

/// Horizontal bars in the brand green, with the value at the end of each bar
/// and the name (and its detail) on the left. Swift Charts, macOS 13+.
/// Barras horizontales en el verde de la marca, con el valor al final de cada
/// barra y el nombre (y su detalle) a la izquierda. Swift Charts, macOS 13+.
private struct CountChart: View {
    struct Row: Identifiable {
        let id: String
        let title: String
        let count: Int
        var detail: String?
    }

    let category: String
    let rows: [Row]

    @ViewState private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Each bar sits low in its band, under its name. / Cada barra va abajo en su franja, bajo su nombre.
    private var rowHeight: CGFloat { rows.contains { $0.detail != nil } ? 46 : 36 }
    private var top: Int { max(rows.map(\.count).max() ?? 0, 1) }

    var body: some View {
        Chart(rows) { row in
            BarMark(
                x: .value(tr("Switches", "Cambios"), shown || reduceMotion ? row.count : 0),
                y: .value(category, row.id),
                height: .fixed(Theme.Size.barHeight + 6)
            )
            .foregroundStyle(Theme.barGradient)
            .clipShape(Capsule())
            .annotation(position: .top, alignment: .leading, spacing: Theme.Spacing.xs) {
                HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.s) {
                    Text(row.title)
                        .font(.callout)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    if let detail = row.detail {
                        Text(detail)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .fixedSize()
            }
            .annotation(position: .trailing, alignment: .leading, spacing: Theme.Spacing.s - 2) {
                Text("\(row.count)")
                    .font(.callout.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.primary)
            }
            .accessibilityLabel(row.title)
            .accessibilityValue("\(row.count)")
        }
        .chartXScale(domain: 0...Double(top) * 1.15)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .frame(height: CGFloat(rows.count) * rowHeight)
        .padding(.top, Theme.Spacing.m)
        .onAppear {
            withAnimation(Theme.motion(.spring(response: 0.6, dampingFraction: 0.85).delay(0.05), reduce: reduceMotion)) { shown = true }
        }
    }
}

// MARK: - About

/// Laid out like the About pane of the menu bar tools it takes after: who
/// made it, how it updates, where to find it, and its license.
/// Dispuesto como el panel Acerca de de las herramientas de barra de menús en
/// las que se inspira: quién la hizo, cómo se actualiza, dónde está y su licencia.
private struct AboutPane: View {
    static let repository = URL(string: "https://github.com/radafdez/keyturn")!

    private var info: [String: Any] { Bundle.main.infoDictionary ?? [:] }
    private var build: String { info["CFBundleVersion"] as? String ?? "dev" }
    private var builtOn: String? {
        guard let raw = info["KeyturnBuildDate"] as? String,
              let date = ISO8601DateFormatter().date(from: raw) else { return nil }
        return date.formatted(.dateTime.year().month(.wide).day().locale(AppLanguage.current.locale))
    }
    private var copyright: String {
        (info["NSHumanReadableCopyright"] as? String)?.replacingOccurrences(of: "Copyright ", with: "") ?? "© 2026 Radames Fernandez. MIT License."
    }

    @ObservedObject var updater = Updater.shared

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.l + 2) {
                VStack(spacing: Theme.Spacing.s - 2) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: Theme.Size.aboutIcon, height: Theme.Size.aboutIcon)
                        .shadow(color: .black.opacity(0.25), radius: 14, y: 6)
                        .accessibilityHidden(true)
                    Text("Keyturn").font(.system(.largeTitle, design: .rounded).bold())
                    Text(tr("Version \(switchVersion) (\(build))", "Versión \(switchVersion) (\(build))"))
                        .font(.callout.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, Theme.Spacing.s + 2)
                        .padding(.vertical, Theme.Spacing.xxs)
                        .background(Capsule().fill(Color.primary.opacity(0.07)))
                    if let builtOn {
                        Text(tr("Built \(builtOn)", "Compilada el \(builtOn)"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Text(tr("One click to put the Supabase CLI on the right account. For you, your terminal and your AI agents.",
                            "Un clic para poner el CLI de Supabase en la cuenta correcta. Para ti, tu terminal y tus agentes de IA."))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, Theme.Spacing.xs)
                }

                GroupBox {
                    VStack(alignment: .leading, spacing: 8) {
                        switch updater.channel {
                        case .sparkle:
                            Text(tr("New versions come from GitHub, signed with the project's key. The app installs them for you and refuses any that is not signed.",
                                    "Las versiones nuevas llegan de GitHub, firmadas con la clave del proyecto. La app las instala por ti y rechaza cualquiera que no lo esté."))
                                .font(.callout)
                                .fixedSize(horizontal: false, vertical: true)
                            Button(tr("Check for Updates…", "Buscar actualizaciones…")) { updater.checkForUpdates() }
                                .disabled(!updater.canCheck)
                        case .manual:
                            Text(tr("This copy was built from source, so it does not update itself. New versions are published on GitHub.",
                                    "Esta copia se compiló desde el código, así que no se actualiza sola. Las versiones nuevas se publican en GitHub."))
                                .font(.callout)
                                .fixedSize(horizontal: false, vertical: true)
                            Button(tr("Open the releases page", "Abrir la página de versiones")) {
                                NSWorkspace.shared.open(Self.repository.appendingPathComponent("releases"))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } label: {
                    Text(tr("Updates", "Actualizaciones")).font(.headline)
                }
                .groupBoxStyle(AboutBoxStyle())

                GroupBox {
                    HStack(spacing: Theme.Spacing.l + 2) {
                        LinkButton(title: "GitHub", icon: "chevron.left.forwardslash.chevron.right", url: Self.repository)
                        LinkButton(title: tr("Report a problem", "Avisar de un fallo"), icon: "exclamationmark.bubble",
                                   url: Self.repository.appendingPathComponent("issues/new/choose"))
                        LinkButton(title: tr("Changes", "Cambios"), icon: "list.bullet.rectangle",
                                   url: Self.repository.appendingPathComponent("blob/main/CHANGELOG.md"))
                        LinkButton(title: tr("License", "Licencia"), icon: "doc.text",
                                   url: Self.repository.appendingPathComponent("blob/main/LICENSE"))
                    }
                    .frame(maxWidth: .infinity)
                } label: {
                    Text(tr("Links", "Enlaces")).font(.headline)
                }
                .groupBoxStyle(AboutBoxStyle())

                Text(copyright)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(Theme.Spacing.xl)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .background(alignment: .top) { AboutBackdrop() }
    }
}

/// A soft wash of the brand colours behind the About pane.
/// Un velo suave con los colores de la marca detrás del panel Acerca de.
private struct AboutBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Theme.tileTop.opacity(scheme == .dark ? 0.9 : 0.10), .clear],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Theme.brand.opacity(scheme == .dark ? 0.22 : 0.16), .clear],
                           center: .top, startRadius: 0, endRadius: 340)
        }
        .frame(height: 380)
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }
}

/// The cards of the About pane: a label above a soft card.
/// Las tarjetas del panel Acerca de: una etiqueta encima de una tarjeta suave.
private struct AboutBoxStyle: GroupBoxStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            configuration.label
                .padding(.leading, Theme.Spacing.xs)
            configuration.content
                .padding(Theme.Spacing.m)
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()
        }
    }
}

private struct LinkButton: View {
    let title: String
    let icon: String
    let url: URL

    var body: some View {
        Button { NSWorkspace.shared.open(url) } label: {
            Label(title, systemImage: icon)
        }
        .buttonStyle(.link)
        .help(url.absoluteString)
    }
}

// MARK: - Small pieces

/// `Text` shows a `String` as it is; this one reads its `code` and *emphasis*.
/// `Text` enseña un `String` tal cual; este lee su `code` y su *énfasis*.
func markdown(_ text: String) -> Text {
    let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
    return Text((try? AttributedString(markdown: text, options: options)) ?? AttributedString(text))
}

/// A code block: commands and configuration to paste, monospaced on a dark
/// background in both appearances. Long lines scroll instead of being cut.
/// Un bloque de código: órdenes y configuración para pegar, en monoespaciada
/// sobre fondo oscuro en los dos modos. Las líneas largas se desplazan en
/// lugar de cortarse.
struct CopyField: View {
    let text: String
    var lines = 1

    @ViewState private var copied = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
        HStack(alignment: lines > 1 ? .top : .center, spacing: Theme.Spacing.xs) {
            ScrollView(.horizontal) {
                Text(text)
                    .font(Theme.Typography.code)
                    .foregroundStyle(Theme.silver)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: true, vertical: true)
                    .padding(.vertical, Theme.Spacing.s + 2)
                    .padding(.leading, Theme.Spacing.m)
                    .padding(.trailing, Theme.Spacing.xs)
            }
            // A fade at the end hints that long lines scroll.
            // Un fundido al final indica que las líneas largas se desplazan.
            .overlay(alignment: .trailing) {
                LinearGradient(colors: [Theme.codeBackground.opacity(0), Theme.codeBackground],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(width: Theme.Spacing.l)
                    .allowsHitTesting(false)
            }
            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
                withAnimation(Theme.motion(Theme.standard, reduce: reduceMotion)) { copied = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    withAnimation(Theme.motion(Theme.standard, reduce: reduceMotion)) { copied = false }
                }
            } label: {
                Image(systemName: copied ? "checkmark.circle.fill" : "doc.on.doc")
                    .foregroundStyle(copied ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(Theme.silver.opacity(0.75)))
                    .replaceSymbolTransition()
                    .frame(width: Theme.Size.iconButton, height: Theme.Size.iconButton)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .hoverHighlight(radius: Theme.Radius.small - 2)
            .padding(.trailing, Theme.Spacing.xs)
            .padding(.top, lines > 1 ? Theme.Spacing.xs : 0)
            .help(copied ? tr("Copied", "Copiado") : tr("Copy", "Copiar"))
            .accessibilityLabel(copied ? tr("Copied", "Copiado") : tr("Copy", "Copiar"))
        }
        .background(shape.fill(Theme.codeBackground))
        .overlay(shape.strokeBorder(Color.white.opacity(contrast == .increased ? 0.3 : 0.08), lineWidth: Theme.Size.hairline))
        .environment(\.colorScheme, .dark)
    }
}

private struct Card<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
    }
}

#if DEBUG
struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        ForEach(SettingsView.Pane.allCases) { pane in
            SettingsView(model: PreviewData.model, pane: pane)
                .frame(width: 760, height: 540)
                .preferredColorScheme(.light)
                .previewDisplayName("\(pane.rawValue) · Light")
            SettingsView(model: PreviewData.model, pane: pane)
                .frame(width: 760, height: 540)
                .preferredColorScheme(.dark)
                .previewDisplayName("\(pane.rawValue) · Dark")
        }
    }
}
#endif
