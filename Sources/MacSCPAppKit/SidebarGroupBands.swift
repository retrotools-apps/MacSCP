import SwiftUI
import macSCPCore

private struct GroupColorsEnabledKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    @Entry var highContrast = false
    @Entry var groupForeground: Color? = nil
    @Entry var usedGroupColors: Set<GroupColor> = []
    var groupColorsEnabled: Bool {
        get { self[GroupColorsEnabledKey.self] }
        set { self[GroupColorsEnabledKey.self] = newValue }
    }
}

/// Joined row backgrounds preserve List's flat, stable row identities while
/// drawing one rounded region around a group and all its visible descendants.
enum SidebarGroupBands {
    struct Group {
        let id: UUID
        let parentID: UUID?
        let name: String
        let colorHue: Double?
        let color: GroupColor?
        init(_ group: StoredGroup) { id = group.id; parentID = group.parentID; name = group.name; colorHue = group.colorHue; color = group.color }
        init(_ group: TunnelGroup) { id = group.id; parentID = group.parentID; name = group.name; colorHue = group.colorHue; color = group.color }
    }
    struct Entry {
        let id: UUID
        let groupID: UUID?
    }
    struct Layer: Equatable {
        let groupID: UUID
        let depth: Int
        let hue: Double
        let color: GroupColor?
        let darkerNeutral: Bool
        let starts: Bool
        let ends: Bool
        let startFraction: Double
        let endFraction: Double
    }

    /// Leave room for the last entry and for each enclosing region to close.
    static func bottomContentInset(for layers: [Layer]) -> CGFloat {
        guard layers.contains(where: \.ends) else { return 0 }
        return 8 + (layers.map { bottomBackgroundInset(for: $0, in: layers) }.max() ?? 0)
    }

    /// A header without visible children needs only the enclosing-frame inset.
    static func headerBottomInset(for layers: [Layer]) -> CGFloat {
        guard let own = layers.last, own.ends else { return 0 }
        return bottomBackgroundInset(for: own, in: layers)
    }

    static func bottomBackgroundInset(for layer: Layer, in layers: [Layer]) -> CGFloat {
        guard layer.ends, layer.depth > 0 else { return 0 }
        let enclosingEnds = layers.filter { $0.ends && $0.depth < layer.depth }.count
        return max(4, CGFloat(enclosingEnds) * 8)
    }

    /// Alternate siblings and nesting levels independently of saved hue choices.
    static func neutralVariants(groups: [Group]) -> [UUID: Bool] {
        let known = Set(groups.map(\.id))
        var result: [UUID: Bool] = [:]
        func assign(_ siblings: [Group], depth: Int) {
            for (index, group) in DisplayNameOrder.sorted(siblings, by: \.name).enumerated() {
                guard result[group.id] == nil else { continue }
                result[group.id] = (index + depth).isMultiple(of: 2) == false
                assign(groups.filter { $0.parentID == group.id }, depth: depth + 1)
            }
        }
        assign(groups.filter { $0.parentID.map { !known.contains($0) } ?? true }, depth: 0)
        return result
    }

    /// Use the complete hierarchy, not visible rows, so filtering and folding
    /// cannot change an item's color. Adjacent siblings use separated hues.
    static func hues(groups: [Group]) -> [UUID: Double] {
        let byID = Dictionary(groups.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var result: [UUID: Double] = [:]
        func assign(_ siblings: [Group], parentHue: Double?) {
            for (index, group) in DisplayNameOrder.sorted(siblings, by: \.name).enumerated() {
                guard result[group.id] == nil else { continue }
                let automaticHue = ((parentHue.map { $0 + 0.19 } ?? 0.62) + Double(index) * 0.61803398875)
                    .truncatingRemainder(dividingBy: 1)
                let hue = group.color?.hue
                    ?? group.colorHue.flatMap { (0..<1).contains($0) ? $0 : nil } ?? automaticHue
                result[group.id] = hue
                assign(groups.filter { $0.parentID == group.id }, parentHue: hue)
            }
        }
        assign(groups.filter { $0.parentID.flatMap { byID[$0] } == nil }, parentHue: nil)
        return result
    }

    static func build(entries: [Entry], groups: [Group]) -> [UUID: [Layer]] {
        let byID = Dictionary(groups.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let hues = hues(groups: groups)
        let neutralVariants = neutralVariants(groups: groups)
        func path(_ id: UUID?) -> [UUID] {
            var result: [UUID] = [], seen: Set<UUID> = []
            var current = id
            while let id = current, let group = byID[id], seen.insert(id).inserted {
                result.append(id); current = group.parentID
            }
            return result.reversed()
        }
        let paths = entries.map { path($0.groupID) }
        var intervals: [UUID: ClosedRange<Int>] = [:]
        for (index, path) in paths.enumerated() {
            for id in path { intervals[id] = (intervals[id]?.lowerBound ?? index)...index }
        }
        return Dictionary(entries.enumerated().map { index, entry in
            let path = paths[index]
            let layers = path.enumerated().compactMap { depth, id -> Layer? in
                guard let interval = intervals[id] else { return nil }
                let count = Double(interval.count)
                return Layer(groupID: id, depth: depth,
                    hue: hues[id] ?? 0.62,
                    color: byID[id]?.color,
                    darkerNeutral: neutralVariants[id] ?? false,
                    starts: index == interval.lowerBound, ends: index == interval.upperBound,
                    startFraction: Double(index - interval.lowerBound) / count,
                    endFraction: Double(index - interval.lowerBound + 1) / count)
            }
            return (entry.id, layers)
        }, uniquingKeysWith: { first, _ in first })
    }

    static func connections(_ rows: [SidebarVisibleRows.Row], visibility: SidebarVisibility,
                            groups: [StoredGroup]) -> [UUID: [Layer]] {
        build(entries: rows.map { row in
            let groupID: UUID?
            switch row.item {
            case .group(let id): groupID = id
            case .session(let id): groupID = visibility.session(id)?.groupID
            }
            return Entry(id: row.id, groupID: groupID)
        }, groups: groups.map(Group.init))
    }

    static func tunnels(_ rows: [TunnelCatalog.SidebarRow], groups: [TunnelGroup]) -> [UUID: [Layer]] {
        build(entries: rows.map { row in
            switch row {
            case .group(let row): Entry(id: row.id, groupID: row.id)
            case .profile(let profile, _): Entry(id: profile.id, groupID: profile.groupID)
            }
        }, groups: groups.map(Group.init))
    }
}

struct SidebarGroupBandBackground: View {
    let layers: [SidebarGroupBands.Layer]
    @Environment(\.colorScheme) private var scheme
    @Environment(\.highContrast) private var highContrast
    @Environment(\.groupColorsEnabled) private var colorsEnabled
    var body: some View {
        ZStack {
            ForEach(layers, id: \.groupID) { layer in
                let base = colorsEnabled ? GroupTintStyle.colorOpacity(dark: scheme == .dark)
                    : GroupNeutralStyle.opacity(darker: layer.darkerNeutral, dark: scheme == .dark)
                let color = colorsEnabled
                    ? (layer.color?.swiftUIColor ?? Color(hue: layer.hue, saturation: scheme == .dark ? 0.38 : 0.45,
                            brightness: scheme == .dark ? 0.94 : 0.82))
                    : Color.primary
                let region = UnevenRoundedRectangle(topLeadingRadius: layer.starts ? 8 : 0,
                    bottomLeadingRadius: layer.ends ? 8 : 0,
                    bottomTrailingRadius: layer.ends ? 8 : 0,
                    topTrailingRadius: layer.starts ? 8 : 0)
                region
                    .fill(highContrast
                        ? AnyShapeStyle(GroupSurfaceStyle.surface(hue: layer.hue, customColor: layer.color,
                            darkerNeutral: layer.darkerNeutral, dark: scheme == .dark, colorsEnabled: colorsEnabled))
                        : AnyShapeStyle(LinearGradient(colors: [color.opacity(base + layer.startFraction * 0.02),
                            color.opacity(base + layer.endFraction * 0.02)], startPoint: .top, endPoint: .bottom)))
                    .background {
                        // Give a nested tint its own base so its hue stays distinct from its parent.
                        if layer.depth > 0 && colorsEnabled && !highContrast {
                            region.fill(DesignTokens.sidebarSurface)
                        }
                    }
                    .padding(.leading, 4 + SidebarIndentation.leading(depth: layer.depth))
                    .padding(.trailing, 4 + SidebarIndentation.leading(depth: layer.depth))
                    .padding(.top, layer.starts ? (layer.depth == 0 ? 8 : 2) : 0)
                    .padding(.bottom, SidebarGroupBands.bottomBackgroundInset(for: layer, in: layers))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Solid list colors, shared by group regions and their connection cards.
@MainActor enum GroupSurfaceStyle {
    static func color(hue: Double, customColor: GroupColor?, darkerNeutral: Bool, dark: Bool, colorsEnabled: Bool) -> GroupColor {
        guard colorsEnabled else {
            return GroupColor(rgb: dark ? (darkerNeutral ? 0x45474A : 0x393B3E)
                : (darkerNeutral ? 0xD4D4D4 : 0xE4E4E4))
        }
        return customColor ?? GroupColor(color: Color(hue: hue, saturation: 0.5, brightness: 0.9))
            ?? GroupColor(rgb: 0x007AFF)
    }

    static func surface(hue: Double, customColor: GroupColor?, darkerNeutral: Bool, dark: Bool, colorsEnabled: Bool) -> Color {
        color(hue: hue, customColor: customColor, darkerNeutral: darkerNeutral,
              dark: dark, colorsEnabled: colorsEnabled).swiftUIColor
    }

    static func foreground(hue: Double, customColor: GroupColor?, darkerNeutral: Bool, dark: Bool, colorsEnabled: Bool) -> Color {
        let surface = color(hue: hue, customColor: customColor, darkerNeutral: darkerNeutral,
                            dark: dark, colorsEnabled: colorsEnabled)
        return surface.relativeLuminance > 0.179 ? .black : .white
    }
}

/// Apply the innermost group's text palette without changing status colors.
struct SidebarGroupForeground: ViewModifier {
    let layers: [SidebarGroupBands.Layer]
    @Environment(\.highContrast) private var highContrast
    @Environment(\.groupColorsEnabled) private var colorsEnabled
    @Environment(\.colorScheme) private var scheme

    private var ink: Color? {
        guard highContrast, let own = layers.last else { return nil }
        return GroupSurfaceStyle.foreground(hue: own.hue, customColor: own.color,
            darkerNeutral: own.darkerNeutral, dark: scheme == .dark, colorsEnabled: colorsEnabled)
    }

    func body(content: Content) -> some View {
        content.environment(\.groupForeground, ink)
            .foregroundStyle(ink ?? .primary, ink?.opacity(0.85) ?? .secondary,
                             ink?.opacity(0.75) ?? .secondary)
    }
}

/// Shared by connection cards and tunnel rows; group tint never replaces status.
struct GroupContentTint: View {
    let hue: Double?
    var darkerNeutral = false
    var customColor: GroupColor? = nil
    @Environment(\.colorScheme) private var scheme
    @Environment(\.highContrast) private var highContrast
    @Environment(\.groupColorsEnabled) private var colorsEnabled
    var body: some View {
        if hue != nil || customColor != nil {
            let color = colorsEnabled
                ? (customColor?.swiftUIColor ?? Color(hue: hue ?? 0.62, saturation: scheme == .dark ? 0.38 : 0.45,
                        brightness: scheme == .dark ? 0.94 : 0.82))
                : Color.primary
            Group {
                if highContrast {
                    GroupSurfaceStyle.surface(hue: hue ?? 0.62, customColor: customColor,
                        darkerNeutral: darkerNeutral, dark: scheme == .dark, colorsEnabled: colorsEnabled)
                } else {
                    color.opacity(colorsEnabled ? GroupTintStyle.colorOpacity(dark: scheme == .dark)
                        : GroupTintStyle.cardNeutralOpacity(darker: darkerNeutral, dark: scheme == .dark))
                }
            }
            .allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}

enum GroupTintStyle {
    /// Soft group backgrounds share a tint strength across the sidebar and cards.
    static func colorOpacity(dark: Bool) -> Double { dark ? 0.28 : 0.32 }
    /// Light cards keep their white surface when group colours are disabled;
    /// the alternating neutral treatment is useful only against dark chrome.
    static func cardNeutralOpacity(darker: Bool, dark: Bool) -> Double {
        dark ? (darker ? 0.09 : 0.045) : 0
    }
    static func tunnelAccentOpacity(dark: Bool) -> Double { dark ? 0.82 : 0.72 }
    static func tunnelRowOpacity(alternate: Bool, dark: Bool) -> Double {
        dark ? (alternate ? 0.035 : 0.018) : 0
    }
}

/// Tunnel rows stay neutral for legibility. Group colour is retained only as
/// a narrow leading accent, so selection and status colours remain dominant.
struct TunnelGroupAccent: View {
    let hue: Double?
    var customColor: GroupColor? = nil
    @Environment(\.colorScheme) private var scheme
    @Environment(\.highContrast) private var highContrast
    @Environment(\.groupColorsEnabled) private var colorsEnabled
    var body: some View {
        if hue != nil || customColor != nil {
            RoundedRectangle(cornerRadius: 1.5)
                .fill(colorsEnabled
                    ? (customColor?.swiftUIColor ?? Color(hue: hue ?? 0.62, saturation: 0.52, brightness: 0.88))
                        .opacity(GroupTintStyle.tunnelAccentOpacity(dark: scheme == .dark))
                    : Color.secondary.opacity(0.28))
                .frame(width: 3)
                .padding(.vertical, 8)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

enum GroupNeutralStyle {
    static func opacity(darker: Bool, dark: Bool) -> Double {
        dark ? (darker ? 0.09 : 0.045) : (darker ? 0.065 : 0.035)
    }
}

/// An sRGB identifier is rendered behind semantic text at bounded opacity.
extension GroupColor {
    var swiftUIColor: Color { Color(.sRGB, red: red, green: green, blue: blue, opacity: 1) }

    @MainActor init?(color: Color) {
        guard let rgb = NSColor(color).usingColorSpace(.sRGB) else { return nil }
        func byte(_ value: CGFloat) -> UInt32 { UInt32((min(1, max(0, value)) * 255).rounded()) }
        self.init(rgb: (byte(rgb.redComponent) << 16) | (byte(rgb.greenComponent) << 8) | byte(rgb.blueComponent))
    }
}

/// One compact, directly accessible picker for both kinds of groups.
struct GroupColorControl: View {
    let hue: Double?
    var color: GroupColor? = nil
    @Binding var isPresented: Bool
    let onChange: (GroupColor?) -> Void
    @Environment(\.highContrast) private var highContrast
    @Environment(\.groupColorsEnabled) private var colorsEnabled
    var body: some View {
        Button { isPresented.toggle() } label: {
            Circle().fill(colorsEnabled
                ? (color?.swiftUIColor ?? hue.map { Color(hue: $0, saturation: 0.5, brightness: 0.85) } ?? Color.secondary.opacity(0.3))
                : Color.secondary.opacity(0.3))
                .overlay { Circle().strokeBorder(Color.primary.opacity(0.2), lineWidth: 1) }
                .frame(width: 12, height: 12).frame(width: 24, height: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!colorsEnabled)
        .help(L10n.string("group.color", "Group color"))
        .accessibilityLabel(L10n.string("group.color", "Group color"))
        .popover(isPresented: $isPresented) {
            GroupColorPicker(hue: hue, color: color, isPresented: $isPresented, onChange: onChange)
        }
    }
}

/// Compact HSB editing without opening the shared system color panel.
struct GroupColorHSB: Equatable {
    var hue: Double
    var saturation: Double
    var brightness: Double

    init(hue: Double, saturation: Double, brightness: Double) {
        self.hue = hue
        self.saturation = saturation
        self.brightness = brightness
    }

    init(color: GroupColor) {
        let maximum = max(color.red, color.green, color.blue)
        let minimum = min(color.red, color.green, color.blue)
        brightness = maximum
        saturation = maximum == 0 ? 0 : (maximum - minimum) / maximum
        hue = color.hue ?? 0
    }

    var color: GroupColor {
        let h = min(1, max(0, hue)) * 6
        let s = min(1, max(0, saturation))
        let v = min(1, max(0, brightness))
        let sector = Int(floor(h)) % 6
        let fraction = h - floor(h)
        let p = v * (1 - s), q = v * (1 - fraction * s), t = v * (1 - (1 - fraction) * s)
        let components: (Double, Double, Double) = switch sector {
        case 0: (v, t, p)
        case 1: (q, v, p)
        case 2: (p, v, t)
        case 3: (p, q, v)
        case 4: (t, p, v)
        default: (v, p, q)
        }
        func byte(_ value: Double) -> UInt32 { UInt32((value * 255).rounded()) }
        return GroupColor(rgb: byte(components.0) << 16 | byte(components.1) << 8 | byte(components.2))
    }
}

enum GroupColorPickerGeometry {
    static func saturationBrightness(at point: CGPoint, in size: CGSize) -> (saturation: Double, brightness: Double) {
        guard size.width > 0, size.height > 0 else { return (0, 0) }
        let saturation = min(1, max(0, point.x / size.width))
        let brightness = 1 - min(1, max(0, point.y / size.height))
        return (saturation, brightness)
    }

    static func hue(at x: CGFloat, width: CGFloat) -> Double {
        guard width > 0 else { return 0 }
        return min(1, max(0, x / width))
    }
}

struct GroupSaturationBrightnessField: View {
    @Binding var color: GroupColorHSB

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                RoundedRectangle(cornerRadius: 7)
                    .fill(Color(hue: color.hue, saturation: 1, brightness: 1))
                    .overlay {
                        RoundedRectangle(cornerRadius: 7).fill(LinearGradient(
                            colors: [.white, .clear], startPoint: .leading, endPoint: .trailing))
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 7).fill(LinearGradient(
                            colors: [.clear, .black], startPoint: .top, endPoint: .bottom))
                    }
                    .overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(.black.opacity(0.12)) }
                Circle()
                    .fill(color.color.swiftUIColor)
                    .frame(width: 15, height: 15)
                    .overlay { Circle().stroke(.white, lineWidth: 2) }
                    .shadow(color: .black.opacity(0.35), radius: 1)
                    .position(
                        x: min(geometry.size.width - 7.5, max(7.5, color.saturation * geometry.size.width)),
                        y: min(geometry.size.height - 7.5, max(7.5, (1 - color.brightness) * geometry.size.height)))
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { gesture in
                let values = GroupColorPickerGeometry.saturationBrightness(
                    at: gesture.location, in: geometry.size)
                color.saturation = values.saturation
                color.brightness = values.brightness
            })
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.string(
            "group.color.saturationBrightness", "Saturation and brightness"))
        .accessibilityValue(color.color.hex)
    }
}

struct GroupHueStrip: View {
    @Binding var hue: Double

    private static let colors = stride(from: 0.0, through: 1.0, by: 1.0 / 6.0)
        .map { Color(hue: $0, saturation: 1, brightness: 1) }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(LinearGradient(colors: Self.colors, startPoint: .leading, endPoint: .trailing))
                    .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(.black.opacity(0.12)) }
                Circle()
                    .fill(Color(hue: hue, saturation: 1, brightness: 1))
                    .frame(width: 15, height: 15)
                    .overlay { Circle().stroke(.white, lineWidth: 2) }
                    .shadow(color: .black.opacity(0.35), radius: 1)
                    .position(x: min(geometry.size.width - 7.5, max(7.5, hue * geometry.size.width)),
                              y: geometry.size.height / 2)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { gesture in
                hue = GroupColorPickerGeometry.hue(at: gesture.location.x, width: geometry.size.width)
            })
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.string("group.color.hue", "Hue"))
    }
}

struct GroupColorPicker: View {
    let hue: Double?
    let color: GroupColor?
    @Binding var isPresented: Bool
    let onChange: (GroupColor?) -> Void
    @Environment(\.usedGroupColors) private var usedColors
    @AppStorage("groupColorSwatches") private var storedSwatches = ""
    @State private var choosingCustom = false
    @State private var customColor: GroupColorHSB
    @State private var selected: GroupColor?

    static let swatches = GroupColorPalette.defaults

    private var palette: [GroupColor] {
        let stored = storedSwatches.split(separator: ",").compactMap { GroupColor(hex: String($0)) }
        var seen: Set<GroupColor> = []
        var values = (stored.isEmpty ? Self.swatches : stored).filter { seen.insert($0).inserted }
        if let selected, !values.contains(selected) { values.append(selected) }
        return values
    }

    init(hue: Double?, color: GroupColor? = nil, isPresented: Binding<Bool> = .constant(true),
         initiallyChoosingCustom: Bool = false,
         onChange: @escaping (GroupColor?) -> Void) {
        self.hue = hue; self.color = color; self.onChange = onChange
        _isPresented = isPresented
        _choosingCustom = State(initialValue: initiallyChoosingCustom)
        _selected = State(initialValue: color)
        _customColor = State(initialValue: color.map(GroupColorHSB.init(color:))
            ?? GroupColorHSB(hue: hue ?? 0.3, saturation: 0.4, brightness: 0.8))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.string("group.color", "Group color")).font(.headline)
            // AppKit sizes a SwiftUI popover when it opens and does not
            // reliably grow it later. Both pages therefore participate in
            // the initial layout; switching only changes visibility.
            ZStack(alignment: .topLeading) {
                paletteEditor
                    .opacity(choosingCustom ? 0 : 1)
                    .disabled(choosingCustom)
                    .allowsHitTesting(!choosingCustom)
                    .accessibilityHidden(choosingCustom)
                customEditor
                    .opacity(choosingCustom ? 1 : 0)
                    .disabled(!choosingCustom)
                    .allowsHitTesting(choosingCustom)
                    .accessibilityHidden(!choosingCustom)
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .padding(14).frame(width: 252)
        .onExitCommand { isPresented = false }
    }

    private var paletteEditor: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView(.vertical) {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(22), spacing: 6), count: 8), spacing: 6) {
                    ForEach(palette, id: \.self) { value in swatch(value) }
                }
            }
            .frame(height: min(160, CGFloat((palette.count + 7) / 8) * 28 - 6))
            Button {
                if let selected { customColor = GroupColorHSB(color: selected) }
                choosingCustom = true
            } label: {
                Label(L10n.string("group.color.custom", "Custom color…"), systemImage: "paintpalette")
            }
            .help(L10n.string("group.color.custom", "Custom color…"))
            .frame(maxWidth: .infinity)
            Divider()
            Button(L10n.string("session.icon.automatic", "Automatic")) {
                selected = nil
                onChange(nil)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var customEditor: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Circle().fill(customColor.color.swiftUIColor).frame(width: 22, height: 22)
                    .overlay { Circle().strokeBorder(Color.primary.opacity(0.2), lineWidth: 1) }
                Text(customColor.color.hex).font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            GroupSaturationBrightnessField(color: $customColor)
                .frame(height: 126)
            GroupHueStrip(hue: $customColor.hue)
                .frame(height: 18)
            HStack {
                Button(L10n.string("common.cancel", "Cancel")) {
                    choosingCustom = false
                }
                Spacer()
                Button(L10n.string("group.color.use", "Use color")) { useCustomColor() }
                    .keyboardShortcut(.defaultAction)
            }
        }
    }

    private func useCustomColor() {
        let value = customColor.color
        let values = GroupColorPalette.adding(value, to: palette, used: usedColors)
        storedSwatches = values.map(\.hex).joined(separator: ",")
        selected = value
        onChange(value)
        choosingCustom = false
    }

    private func swatch(_ value: GroupColor) -> some View {
        Button { selected = value; onChange(value) } label: {
            Circle().fill(value.swiftUIColor)
                .overlay {
                    Circle().strokeBorder(Color.primary.opacity(selected == value ? 0.9 : 0.2),
                                          lineWidth: selected == value ? 2 : 1)
                }
                .overlay {
                    if selected == value {
                        Image(systemName: "checkmark").font(.system(size: 10, weight: .bold))
                            .foregroundStyle(value.relativeLuminance > 0.179 ? .black : .white)
                            .accessibilityHidden(true)
                            .help(value.hex)
                    }
                }
                .frame(width: 22, height: 22)
        }
        .buttonStyle(.plain)
        .help(value.hex)
        .accessibilityLabel(value.hex)
        .accessibilityAddTraits(selected == value ? .isSelected : [])
    }
}

/// Compact custom-color editor shared by connection and tunnel icons.
/// Edits remain local until the user applies the color.
struct CustomIconColorPicker: View {
    @State private var color: GroupColorHSB
    let onCancel: () -> Void
    let onUse: (GroupColor) -> Void

    init(color: GroupColor, onCancel: @escaping () -> Void,
         onUse: @escaping (GroupColor) -> Void) {
        _color = State(initialValue: GroupColorHSB(color: color))
        self.onCancel = onCancel
        self.onUse = onUse
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.string("session.appearance.color", "Icon color")).font(.headline)
            HStack(spacing: 8) {
                Circle().fill(color.color.swiftUIColor).frame(width: 22, height: 22)
                    .overlay { Circle().strokeBorder(Color.primary.opacity(0.2), lineWidth: 1) }
                Text(color.color.hex).font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            GroupSaturationBrightnessField(color: $color).frame(height: 126)
            GroupHueStrip(hue: $color.hue).frame(height: 18)
            HStack {
                Button(L10n.string("common.cancel", "Cancel"), action: onCancel)
                Spacer()
                Button(L10n.string("group.color.use", "Use color")) { onUse(color.color) }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(14).frame(width: 252)
        .onExitCommand(perform: onCancel)
    }
}
