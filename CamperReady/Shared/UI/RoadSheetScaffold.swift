import SwiftUI

struct RoadSheetScaffold<Content: View>: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    let icon: Image
    let content: Content

    init(
        eyebrow: String,
        title: String,
        subtitle: String,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) {
        self.init(eyebrow: eyebrow, title: title, subtitle: subtitle, icon: Image(systemName: systemImage), content: content)
    }

    init(
        eyebrow: String,
        title: String,
        subtitle: String,
        icon: Image,
        @ViewBuilder content: () -> Content
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.content = content()
    }

    var body: some View {
        AppCanvas {
            VStack(spacing: 0) {
                Label { Text(subtitle) } icon: { icon }
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.petrol)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 10)
                    .background(AppTheme.mintSoft)
                content.roadFormSurface()
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }
}


private struct RoadFormModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(Color.clear)
    }
}

extension View {
    func roadFormSurface() -> some View {
        modifier(RoadFormModifier())
    }
}

/// Keep units visible while editing, including at accessibility sizes.
struct MeasurementRow<Field: View>: View {
    @Environment(\.dynamicTypeSize) private var size
    let label: String
    let field: Field

    init(_ label: String, @ViewBuilder field: () -> Field) {
        self.label = label
        self.field = field()
    }

    var body: some View {
        let stacked = size.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
            Text(label)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityHidden(true)
            field.frame(width: stacked ? nil : 106)
        }
    }
}
