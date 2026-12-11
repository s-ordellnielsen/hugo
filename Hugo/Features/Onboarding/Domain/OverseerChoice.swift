/// The group overseer the user picked from Contacts during onboarding.
nonisolated struct OverseerChoice: Equatable {
    let fullName: String
    let phoneNumber: String
    let firstName: String
    let lastName: String

    static let empty = OverseerChoice(fullName: "", phoneNumber: "", firstName: "", lastName: "")
}
