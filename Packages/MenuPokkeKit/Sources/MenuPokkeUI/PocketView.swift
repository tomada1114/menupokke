import MenuPokkeCore
import SwiftUI

/// Compact launcher and an expanded, editable layout share a single model.
public struct PocketView: View {
    @Bindable private var model: Pocket
    private let editing: Bool
    private let action: (PocketAction) -> Void
    @State private var name = ""
    @State private var highlighted: String?
    /// Presents the layout or the permission recovery action.
    public var body: some View {
        VStack(alignment: .leading, spacing: Metrics.gap) {
            header
            if model.invalid { Text(Words.invalid) } else if !model.trusted {
                Label(Words.access, systemImage: "hand.raised").fixedSize(
                    horizontal: false,
                    vertical: true,
                )
                Button(Words.grant) { action(.grant) }
                    .buttonStyle(.borderedProminent)
            } else {
                if model.failed { Text(Words.failed).foregroundStyle(.orange) }
                if editing { editor } else { tray }
            }
            Divider()
            footer
        }
        .padding(Metrics.inset)
        .frame(width: editing ? Metrics.editorWidth : Metrics.trayWidth)
    }

    private var header: some View {
        HStack {
            Label("MenuPokke", systemImage: "tray.full.fill").font(.headline)
            Spacer()
            if model.paused { Text(Words.paused).font(.caption).foregroundStyle(.secondary) }
            if model.paused || !model.tucked.isEmpty {
                Button(model.paused ? Words.resume : Words.restore) { action(.toggle) }
                    .controlSize(.small)
            }
        }
    }

    private var footer: some View {
        HStack {
            if editing {
                Toggle(Words.hover, isOn: $model.hover)
                Toggle(
                    Words.login,
                    isOn: Binding(get: { model.login }, set: { action(.login($0)) }),
                )
            } else {
                Text(model.shortcut ? Words.shortcut : Words.conflict).foregroundStyle(.secondary)
                    .font(.caption)
            }
            Spacer()
            if editing { Button(Words.refresh) { action(.refresh) } } else {
                Button { action(.settings) } label: {
                    Label(Words.settings, systemImage: "gearshape")
                }.keyboardShortcut(",")
            }
            Button { action(.quit) } label: { Label(Words.quit, systemImage: "power") }
                .keyboardShortcut("q")
        }
        .labelStyle(.iconOnly).buttonStyle(.borderless)
    }

    @ViewBuilder private var tray: some View {
        if model.tucked.isEmpty {
            Button(Words.empty) { action(.settings) }
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)
                .padding(
                    .vertical,
                    Metrics.gap,
                )
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: Metrics.compact) {
                    ForEach(model.sections, id: \.self) { index in
                        let keys = model.items(index).filter { model.running.contains($0) }
                        if !keys.isEmpty {
                            if model.sections.count > 1 {
                                Text(verbatim: model.title(index)).font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            LazyVGrid(columns: Array(
                                repeating: GridItem(.flexible()),
                                count: Metrics.columns,
                            )) {
                                ForEach(keys, id: \.self) { key in tile(key) }
                            }
                        }
                    }
                }
            }
            .frame(height: min(
                Metrics.maxHeight,
                CGFloat(
                    model.sections
                        .reduce(0) { count, index in
                            count + (model.items(index).count + Metrics.columns - 1) / Metrics
                                .columns
                        },
                ) * Metrics.rowHeight +
                    (model.sections.count > 1 ? CGFloat(model.sections.count) * Metrics
                        .iconSize : 0),
            ))
            Text(Words.reveal).font(.caption).foregroundStyle(.secondary).fixedSize(
                horizontal: false,
                vertical: true,
            )
        }
    }

    @ViewBuilder private var editor: some View {
        Text(Words.hint)
        Text(Words.warning).font(.callout).foregroundStyle(.secondary).fixedSize(
            horizontal: false,
            vertical: true,
        )
        HStack(alignment: .top, spacing: Metrics.gutter) {
            ScrollView { section(nil, keys: model.visible) }
            Divider()
            ScrollView { VStack(spacing: Metrics.gap) {
                ForEach(model.sections, id: \.self) { index in section(
                    index,
                    keys: model.items(index),
                )
                }
            }
            }
        }
        .frame(height: Metrics.listHeight)
        HStack {
            TextField(String(localized: Words.group), text: $name).onSubmit(add)
            Button(Words.add, action: add).disabled(name.isEmpty)
        }
        Text(model.shortcut ? Words.shortcut : Words.conflict).font(.caption)
        if model.loginError { Text(Words.loginError).foregroundStyle(.orange) }
    }

    /// Constructs the instance without prompting for system access.
    public init(model: Pocket, editing: Bool, action: @escaping (PocketAction) -> Void) {
        self.model = model
        self.editing = editing
        self.action = action
    }

    private func tile(_ key: String) -> some View {
        let art = AppArtwork(key)
        return IconControl(image: art.image, name: art.name) { action(.open(key, $0)) }
            .frame(width: Metrics.tileSize, height: Metrics.tileSize)
            .background(
                .primary.opacity(highlighted == key ? Metrics.highlight : 0),
                in: RoundedRectangle(cornerRadius: Metrics.radius),
            )
            .onHover { highlighted = $0 ? key : nil }
            .help(art.name)
    }

    private func add() { model.add(name); name = "" }

    private func section(_ index: Int?, keys: [String]) -> some View {
        VStack(alignment: .leading, spacing: Metrics.small) {
            HStack {
                Text(verbatim: index.map(model.title) ?? String(localized: Words.visible))
                    .font(.headline)
                Spacer()
                if let index, index > 0 {
                    Button { model.remove(index) } label: {
                        Label(Words.remove, systemImage: "trash")
                    }
                    .labelStyle(.iconOnly)
                }
            }
            ForEach(keys, id: \.self) { key in row(key, index: index) }
            Color.clear.frame(height: Metrics.gutter)
        }
        .padding(Metrics.sectionInset)
        .frame(maxWidth: .infinity)
        .background(
            .quaternary,
            in: RoundedRectangle(cornerRadius: Metrics.gap),
        )
        .dropDestination(for: String.self) { values, _ in
            drop(values, index: index, before: nil)
        }
    }

    private func drop(_ values: [String], index: Int?, before: String?) -> Bool {
        guard let key = values.first else {
            return false
        }
        model.move(key, to: index, before: before)
        return true
    }

    private func row(_ key: String, index: Int?) -> some View {
        let art = AppArtwork(key)
        return HStack {
            Image(nsImage: art.image)
                .resizable()
                .accessibilityHidden(true)
                .frame(width: Metrics.iconSize, height: Metrics.iconSize)
            Text(verbatim: art.name).lineLimit(1)
            Spacer()
            if !model.running.contains(key) { Text(Words.offline).font(.caption) }
            Button { model.move(key, to: index == nil ? 0 : nil, before: nil) } label: {
                Label(
                    index == nil ? Words.move : Words.back,
                    systemImage: index == nil ? "plus.circle" : "arrow.uturn.left.circle",
                )
            }
            .labelStyle(.iconOnly).buttonStyle(.borderless)
        }
        .padding(Metrics.small)
        .contentShape(Rectangle())
        .draggable(key)
        .dropDestination(for: String.self) { values, _ in
            drop(values, index: index, before: key)
        }
    }
}
