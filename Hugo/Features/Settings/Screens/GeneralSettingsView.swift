import SwiftUI

struct GeneralSettingsView: View {
    @AppStorage(UserDefaultsKeys.publisherStatus) private var statusID = ""
    @AppStorage(UserDefaultsKeys.plannerTargetBase) private var base: PlannerTargetBase = .monthlyGoal
    @AppStorage(UserDefaultsKeys.plannerExtraHours) private var extraHours = 0

    private var status: PublisherStatus? { PublisherStatus.status(for: statusID) }

    var body: some View {
        List {
            Section {
                NavigationLink(destination: PlannerTargetSettingsView()) {
                    LabeledContent {
                        Text(
                            PlannerTarget.settingSummary(
                                base: base, extraHours: extraHours, status: status)
                        )
                        .foregroundStyle(.secondary)
                    } label: {
                        Label("planner.target.title", systemImage: "calendar")
                    }
                }
            }
        }
        .readableListWidth()
        .editorialNavigationTitle("settings.group.settings.general")
    }
}

#Preview {
    GeneralSettingsView()
}
