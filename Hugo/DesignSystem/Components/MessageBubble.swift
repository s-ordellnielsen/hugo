import SwiftUI

/// A message the user sends, drawn as a blue bubble on the trailing side.
/// The text is white on a soft blue gradient, with the small corner at the bottom trailing edge.
struct MessageBubble: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.body)
            .foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)
            .padding(HugoLayout.Spacing.spacious)
            .background(
                LinearGradient(
                    colors: [Color.blue.mix(with: .white, by: 0.25), .blue],
                    startPoint: .top, endPoint: .bottom),
                in: UnevenRoundedRectangle(
                    topLeadingRadius: 20, bottomLeadingRadius: 20,
                    bottomTrailingRadius: 6, topTrailingRadius: 20)
            )
            .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

#Preview {
    MessageBubble(text: "Hi John!\nHere is my report for December.\n\nField Service: 45 h\nBible studies: 3")
        .padding()
        .background(Color(.systemGroupedBackground))
}
