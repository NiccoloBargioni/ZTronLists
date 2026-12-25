import SwiftUI
import ZTronLists

// The README's examples, compiled so that they cannot drift from the API. Nothing shows these views.

struct ReadmeFruit: Identifiable {
    let id: Int
    let name: String
}

/// README, "Usage".
struct ReadmeFruits: View {
    let fruits: [ReadmeFruit]
    @State private var size = CGSize.zero
    @State private var contentSize = CGSize.zero

    var body: some View {
        ZTronList {
            ZTronSection("Fruits") {
                ZTronForEach(fruits) { fruit in
                    Label(fruit.name, systemImage: "leaf")
                }
            }
            ZTronSection {
                Button("Add a fruit") { /* … */ }
                Button("Remove all", role: .destructive) { /* … */ }
            } footer: {
                Text("Fruits are kept on this device.")
            }
        }
        .ztronListStyle(.insetGrouped)
        .ztronListLazyLoading(true)
        .ztronListSize($size)
        .ztronListContentSize($contentSize)
    }
}

/// README, "Lazy or all at once", "Size" and the shorthand initializers.
struct ReadmeVariants: View {
    let items: [ReadmeFruit]
    @State private var size = CGSize.zero
    @State private var contentSize = CGSize.zero

    var body: some View {
        VStack {
            ZTronList(items) { item in Text(item.name) }
                .ztronListLazyLoading(false)
            ZTronList(items, id: \.name) { item in Text(item.name) }
                .ztronListGeneration(.classic)
                .environment(\.ztronDefaultMinListRowHeight, 60)
            ZTronList(0..<3) { index in Text(verbatim: "\(index)") }
                .ztronListSize($size)
                .ztronListContentSize($contentSize)
            ScrollView {
                Text("Header")
                ZTronList {
                    Text("Row")
                        .ztronListRowBackground(Color.yellow)
                        .ztronListRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                        .ztronListRowSeparator(.hidden, edges: .bottom)
                        .ztronListRowSeparatorTint(.red, edges: .top)
                        .ztronListRowHighlighted(false)
                }
                .ztronListScrollContainer(.none)
                .ztronListLazyLoading(false)
                Text("Footer")
            }
        }
        .onPreferenceChange(ZTronListSizePreferenceKey.self) { _ in }
        .onPreferenceChange(ZTronListContentSizePreferenceKey.self) { _ in }
    }
}
