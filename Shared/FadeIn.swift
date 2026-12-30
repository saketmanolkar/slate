import Foundation
import zlib

enum DraftError: LocalizedError {
    case archive, xml, empty, mapping, seed
    var errorDescription: String? {
        switch self {
        case .archive: "Choose a valid, unencrypted Fade In file up to 16 MB with a script under 8 MB."
        case .xml: "Slate couldn’t read the screenplay paragraphs in this draft."
        case .empty: "The screenplay has no readable scene headings."
        case .mapping: "Choose a different original scene for each heading, or mark it as new."
        case .seed: "The local DATURA files don’t match the reviewed starting index. Your film is unchanged."
        }
    }
}

// A deliberately narrow ZIP reader. Never extract archive paths to disk. The central
// directory contains the real lengths when Fade In streams a data descriptor.
private struct ScriptArchive {
    static let limit = 16 * 1024 * 1024
    let bytes: [UInt8]

    func word(_ i: Int) -> Int { Int(bytes[i]) | Int(bytes[i+1]) << 8 }
    func long(_ i: Int) -> Int { word(i) | word(i+2) << 16 }

    func xml() throws -> Data {
        let count = bytes.count
        guard count >= 22, count <= Self.limit,
              let end = stride(from: count-22, through: max(0, count-65557), by: -1).first(where: {
                  long($0) == 0x06054b50 && $0 + 22 + word($0+20) == count
              }), long(end+4) == 0, word(end+8) == word(end+10),
              (1...512).contains(word(end+10)) else { throw DraftError.archive }
        let directory = long(end+16)
        guard directory + long(end+12) == end else { throw DraftError.archive }
        var pos = directory
        var result: Data?
        for _ in 0..<word(end+10) {
            guard pos + 46 <= end, long(pos) == 0x02014b50, word(pos+8) & 1 == 0 else {
                throw DraftError.archive
            }
            let nameEnd = pos + 46 + word(pos+28)
            let next = nameEnd + word(pos+30) + word(pos+32)
            guard next <= end, let name = String(bytes: bytes[pos+46..<nameEnd], encoding: .utf8),
                  !name.hasPrefix("/"), !name.contains("\\"), !name.contains("\0"),
                  !name.split(separator: "/").contains("..") else { throw DraftError.archive }
            defer { pos = next }
            guard name == "document.xml" else { continue }
            let method = word(pos+10)
            let offset = long(pos+42)
            let size = long(pos+24)
            guard result == nil, (1...8_388_608).contains(size),
                  offset + 30 <= directory, long(offset) == 0x04034b50,
                  word(offset+6) == word(pos+8), word(offset+8) == method else { throw DraftError.archive }
            let finish = offset + 30 + word(offset+26)
            let start = finish + word(offset+28)
            let stop = start + long(pos+20)
            guard start < stop, stop <= directory,
                  bytes[offset+30..<finish].elementsEqual(name.utf8) else { throw DraftError.archive }
            let data: Data
            switch method {
            case 0: data = Data(bytes[start..<stop])
            case 8: data = try inflateXML(Array(bytes[start..<stop]), size: size)
            default: throw DraftError.archive
            }
            let crc = data.withUnsafeBytes { crc32(0, $0.bindMemory(to: Bytef.self).baseAddress, uInt(data.count)) }
            guard data.count == size, crc == long(pos+16) else { throw DraftError.archive }
            result = data
        }
        guard pos == end, let result else { throw DraftError.archive }
        return result
    }

    private func inflateXML(_ input: [UInt8], size: Int) throws -> Data {
        var stream = z_stream()
        guard inflateInit2_(&stream, -MAX_WBITS, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size)) == Z_OK
        else { throw DraftError.archive }
        defer { inflateEnd(&stream) }
        var output = Data(count: size + 1)
        let status = input.withUnsafeBufferPointer { src in
            output.withUnsafeMutableBytes { dst in
                stream.next_in = UnsafeMutablePointer(mutating: src.baseAddress)
                stream.avail_in = uInt(input.count)
                stream.next_out = dst.bindMemory(to: Bytef.self).baseAddress
                stream.avail_out = uInt(size + 1)
                return inflate(&stream, Z_FINISH)
            }
        }
        guard status == Z_STREAM_END, stream.total_out == size, stream.avail_in == 0 else {
            throw DraftError.archive
        }
        output.removeLast()
        return output
    }
}

struct Draft {
    typealias Paragraph = Screenplay.Paragraph
    let bytes: Data
    let filename: String
    let paragraphs: [Paragraph]

    init(url: URL) throws {
        guard url.pathExtension.lowercased() == "fadein" else { throw DraftError.archive }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        guard let data = try file.read(upToCount: ScriptArchive.limit + 1) else { throw DraftError.archive }
        try self.init(bytes: data, filename: url.lastPathComponent)
    }

    init(bytes: Data, filename: String) throws {
        guard bytes.count <= ScriptArchive.limit else { throw DraftError.archive }
        self.filename = filename
        self.bytes = bytes
        let xml = try ScriptArchive(bytes: Array(bytes)).xml()
        paragraphs = try ParagraphReader().read(xml)
    }
}

private final class ParagraphReader: NSObject, XMLParserDelegate {
    private var path: [String] = []
    private var paragraphs: [Draft.Paragraph] = []
    private var style = ""
    private var text = ""
    private var sawText = false
    private var capturing = false

    func read(_ xml: Data) throws -> [Draft.Paragraph] {
        guard let source = String(data: xml, encoding: .utf8), !source.contains("\0"),
              !source.contains("<!DOCTYPE"), !source.contains("<!ENTITY") else { throw DraftError.xml }
        let parser = XMLParser(data: xml)
        parser.shouldResolveExternalEntities = false
        parser.delegate = self
        guard parser.parse(), parser.parserError == nil, path.isEmpty else { throw DraftError.xml }
        guard paragraphs.contains(where: { $0.style == "Scene Heading" }) else { throw DraftError.empty }
        return paragraphs
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName: String?, attributes: [String: String] = [:]) {
        path.append(elementName)
        guard path.count <= 64 else { parser.abortParsing(); return }
        guard path.starts(with: ["document", "paragraphs", "para"]) else { return }
        if path.count == 3 {
            text = ""
            style = "Normal Text"
            sawText = false
        } else if path.count == 4 && elementName == "style" {
            style = attributes["basestyle"] ?? style
        } else if path.count == 4 && elementName == "text" {
            capturing = true
            sawText = true
        } else if capturing && elementName == "br" {
            text += "\n"
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if capturing { text += string }
    }

    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
        if capturing { text += String(decoding: CDATABlock, as: UTF8.self) }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?,
                qualifiedName: String?) {
        defer { path.removeLast() }
        if path.count == 4 && elementName == "text" { capturing = false }
        guard path == ["document", "paragraphs", "para"] else { return }
        guard sawText, paragraphs.count < 30_000,
              style != "Scene Heading" || !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { parser.abortParsing(); return }
        paragraphs.append(Draft.Paragraph(style: style, text: text))
    }
}
