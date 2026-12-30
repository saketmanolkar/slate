import SwiftUI
import PDFKit

struct ScreenplayPage: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            #if os(macOS)
            Text("Screenplay").font(.largeTitle.bold())
            #endif
            ScreenplayResource()
        }
        #if os(iOS)
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .navigationTitle("Screenplay")
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(SlateStyle(scheme).canvas)
    }
}

struct PDFReader {
    let document: PDFDocument
    func makeReader() -> PDFView {
        let reader = PDFView()
        reader.document = document
        reader.autoScales = true
        return reader
    }
}

#if os(macOS)
extension PDFReader: NSViewRepresentable {
    func makeNSView(context: Context) -> PDFView { makeReader() }
    func updateNSView(_ view: PDFView, context: Context) {}
}
#else
extension PDFReader: UIViewRepresentable {
    func makeUIView(context: Context) -> PDFView { makeReader() }
    func updateUIView(_ view: PDFView, context: Context) {}
}
#endif
