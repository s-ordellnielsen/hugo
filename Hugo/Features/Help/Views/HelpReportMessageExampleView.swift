import SwiftUI

/// The report message card: the blue bubble the overseer receives, built by `ReportComposer`.
struct HelpReportMessageExampleView: View {
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar

    var body: some View {
        HelpCallout {
            VStack(alignment: .leading, spacing: HugoLayout.Spacing.regular) {
                HelpExampleEyebrow(key: "help.example.message.eyebrow")

                MessageBubble(
                    text: HelpReportMessageExample.body(now: .now, calendar: calendar, locale: locale))

                Text("help.example.message.footnote")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    ScrollView {
        HelpReportMessageExampleView()
            .padding()
    }
    .background(Color(.systemGroupedBackground))
}

#Preview("Dark") {
    ScrollView {
        HelpReportMessageExampleView()
            .padding()
    }
    .background(Color(.systemGroupedBackground))
    .preferredColorScheme(.dark)
}

#Preview("Danish") {
    ScrollView {
        HelpReportMessageExampleView()
            .padding()
    }
    .background(Color(.systemGroupedBackground))
    .environment(\.locale, Locale(identifier: "da"))
}

#Preview("Accessibility text") {
    ScrollView {
        HelpReportMessageExampleView()
            .padding()
    }
    .background(Color(.systemGroupedBackground))
    .dynamicTypeSize(.accessibility3)
}
