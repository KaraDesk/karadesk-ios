import Foundation

enum CanvasAction: Decodable, Sendable, Equatable, Hashable {
    case submit
    case url(URL)
    case sheet(URL)

    private enum CodingKeys: String, CodingKey {
        case type
        case url
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)

        switch type {
        case "submit":
            self = .submit
        case "url":
            guard let url = container.decodeURL(.url), ["http", "https"].contains(url.scheme?.lowercased() ?? "") else {
                throw DecodingError.dataCorruptedError(forKey: .url, in: container, debugDescription: "Invalid URL")
            }

            self = .url(url)
        case "sheet":
            guard let url = container.decodeURL(.url), url.scheme?.lowercased() == "https" else {
                throw DecodingError.dataCorruptedError(forKey: .url, in: container, debugDescription: "Invalid sheet URL")
            }

            self = .sheet(url)
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Unsupported action: \(type)")
        }
    }
}

struct CanvasOption: Decodable, Sendable, Equatable, Identifiable {
    var id: String
    var text: String
    var disabled: Bool

    private enum CodingKeys: String, CodingKey {
        case id
        case text
        case disabled
    }

    init(id: String, text: String, disabled: Bool = false) {
        self.id = id
        self.text = text
        self.disabled = disabled
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        text = try container.decode(String.self, forKey: .text)
        disabled = container.decode(.disabled, default: false)
    }
}

enum CanvasSaveState: String, Decodable, Sendable, Equatable {
    case unsaved
    case saved
    case failed
}

struct CanvasListItem: Decodable, Sendable, Equatable, Identifiable {
    var id: String
    var title: String
    var subtitle: String?
    var tertiaryText: String?
    var image: URL?
    var imageWidth: Double?
    var imageHeight: Double?
    var roundedImage: Bool
    var disabled: Bool
    var action: CanvasAction?

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case subtitle
        case tertiaryText
        case image
        case imageWidth
        case imageHeight
        case roundedImage
        case disabled
        case action
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        subtitle = container.decodeLenient(.subtitle)
        tertiaryText = container.decodeLenient(.tertiaryText)
        image = container.decodeURL(.image).flatMap { $0.scheme?.lowercased() == "https" ? $0 : nil }
        imageWidth = container.decodeLenient(.imageWidth)
        imageHeight = container.decodeLenient(.imageHeight)
        roundedImage = container.decode(.roundedImage, default: false)
        disabled = container.decode(.disabled, default: false)
        action = container.decodeLenient(.action)
    }
}

enum CanvasComponent: Decodable, Sendable, Equatable {
    case text(Text)
    case image(Image)
    case dataTable([Field])
    case list(items: [CanvasListItem], disabled: Bool)
    case divider(compact: Bool)
    case spacer(Spacing)
    case button(Button)
    case input(Input)
    case textarea(TextArea)
    case dropdown(Choice)
    case singleSelect(Choice)
    case checkbox(Choice)

    enum Alignment: String, Decodable, Sendable, Equatable {
        case left
        case center
        case right
        case fullWidth = "full_width"
    }

    enum TextStyle: String, Decodable, Sendable, Equatable {
        case header
        case paragraph
        case muted
        case error
    }

    enum Spacing: String, Decodable, Sendable, Equatable {
        case xs
        case s
        case m
        case l
        case xl

        var points: Double {
            switch self {
            case .xs: 4
            case .s: 8
            case .m: 16
            case .l: 24
            case .xl: 40
            }
        }
    }

    enum ButtonStyle: String, Decodable, Sendable, Equatable {
        case primary
        case secondary
        case link
    }

    struct Text: Sendable, Equatable {
        var text: String
        var align: Alignment
        var style: TextStyle
        var compact: Bool
    }

    struct Image: Sendable, Equatable {
        var url: URL
        var width: Double
        var height: Double
        var align: Alignment
        var rounded: Bool
        var compact: Bool
        var link: URL?
    }

    struct Field: Decodable, Sendable, Equatable {
        var field: String
        var value: String
    }

    struct Button: Sendable, Equatable {
        var id: String
        var label: String
        var action: CanvasAction
        var style: ButtonStyle
        var disabled: Bool
    }

    struct Input: Sendable, Equatable {
        var id: String
        var label: String?
        var placeholder: String?
        var value: String
        var action: CanvasAction?
        var saveState: CanvasSaveState
        var disabled: Bool
    }

    struct TextArea: Sendable, Equatable {
        var id: String
        var label: String?
        var placeholder: String?
        var value: String
        var error: Bool
        var disabled: Bool
    }

    struct Choice: Sendable, Equatable {
        var id: String
        var label: String?
        var options: [CanvasOption]
        var value: [String]
        var action: CanvasAction?
        var saveState: CanvasSaveState
        var disabled: Bool
    }

    private enum CodingKeys: String, CodingKey {
        case type
        case id
        case text
        case align
        case style
        case bottomMargin
        case url
        case width
        case height
        case rounded
        case action
        case items
        case disabled
        case size
        case label
        case placeholder
        case value
        case saveState
        case error
        case options
        case option
    }

    var interactiveID: String? {
        switch self {
        case let .button(button): button.id
        case let .input(input): input.id
        case let .textarea(textarea): textarea.id
        case let .dropdown(choice), let .singleSelect(choice), let .checkbox(choice): choice.id
        default: nil
        }
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        let compact = (container.decodeLenient(.bottomMargin) as String?) == "none"

        switch type {
        case "text":
            self = .text(Text(
                text: try container.decode(String.self, forKey: .text),
                align: container.decode(.align, default: .left),
                style: container.decode(.style, default: .paragraph),
                compact: compact
            ))
        case "image":
            guard let url = container.decodeURL(.url), url.scheme?.lowercased() == "https" else {
                throw DecodingError.dataCorruptedError(forKey: .url, in: container, debugDescription: "Invalid image URL")
            }

            var link: URL?

            if case let .url(target)? = container.decodeLenient(.action) as CanvasAction? {
                link = target
            }

            self = .image(Image(
                url: url,
                width: container.decode(.width, default: 64),
                height: container.decode(.height, default: 64),
                align: container.decode(.align, default: .left),
                rounded: container.decode(.rounded, default: false),
                compact: compact,
                link: link
            ))
        case "data-table":
            self = .dataTable(container.decodeLossyArray(.items))
        case "list":
            self = .list(items: container.decodeLossyArray(.items), disabled: container.decode(.disabled, default: false))
        case "divider":
            self = .divider(compact: compact)
        case "spacer":
            self = .spacer(container.decode(.size, default: .s))
        case "button":
            self = .button(Button(
                id: try container.decode(String.self, forKey: .id),
                label: try container.decode(String.self, forKey: .label),
                action: try container.decode(CanvasAction.self, forKey: .action),
                style: container.decode(.style, default: .primary),
                disabled: container.decode(.disabled, default: false)
            ))
        case "input":
            self = .input(Input(
                id: try container.decode(String.self, forKey: .id),
                label: container.decodeLenient(.label),
                placeholder: container.decodeLenient(.placeholder),
                value: container.decode(.value, default: ""),
                action: container.decodeLenient(.action),
                saveState: container.decode(.saveState, default: .unsaved),
                disabled: container.decode(.disabled, default: false)
            ))
        case "textarea":
            self = .textarea(TextArea(
                id: try container.decode(String.self, forKey: .id),
                label: container.decodeLenient(.label),
                placeholder: container.decodeLenient(.placeholder),
                value: container.decode(.value, default: ""),
                error: container.decode(.error, default: false),
                disabled: container.decode(.disabled, default: false)
            ))
        case "dropdown", "single-select", "checkbox":
            var options: [CanvasOption] = container.decodeLossyArray(.options)

            if options.isEmpty {
                options = container.decodeLossyArray(.option)
            }

            let value: [String] = type == "checkbox"
                ? container.decode(.value, default: [])
                : [(container.decodeLenient(.value) as String?)].compactMap { $0 }.filter { !$0.isEmpty }
            let choice = Choice(
                id: try container.decode(String.self, forKey: .id),
                label: container.decodeLenient(.label),
                options: options,
                value: value,
                action: type == "single-select" ? container.decodeLenient(.action) : nil,
                saveState: container.decode(.saveState, default: .unsaved),
                disabled: container.decode(.disabled, default: false)
            )

            guard !options.isEmpty else {
                throw DecodingError.dataCorruptedError(forKey: .options, in: container, debugDescription: "No options")
            }

            switch type {
            case "dropdown": self = .dropdown(choice)
            case "single-select": self = .singleSelect(choice)
            default: self = .checkbox(choice)
            }
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Unsupported component: \(type)")
        }
    }
}

struct CanvasContent: Decodable, Sendable, Equatable {
    var components: [CanvasComponent]

    private enum CodingKeys: String, CodingKey {
        case components
    }

    init(components: [CanvasComponent]) {
        self.components = components
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        components = container.decodeLossyArray(.components)
    }
}

struct AppCard: Decodable, Sendable, Equatable {
    var installId: Int?
    var integrationKey: String?
    var name: String
    var cardId: String?
    var content: CanvasContent?
    var completed: Bool
    var error: String?

    private enum CodingKeys: String, CodingKey {
        case installId
        case integrationKey
        case name
        case cardId
        case content
        case completed
        case error
    }

    init(installId: Int?, integrationKey: String?, name: String, cardId: String?, content: CanvasContent?, completed: Bool, error: String?) {
        self.installId = installId
        self.integrationKey = integrationKey
        self.name = name
        self.cardId = cardId
        self.content = content
        self.completed = completed
        self.error = error
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        installId = container.decodeLenient(.installId)
        integrationKey = container.decodeLenient(.integrationKey)
        name = container.decode(.name, default: "")
        cardId = container.decodeLenient(.cardId)
        content = container.decodeLenient(.content)
        completed = container.decode(.completed, default: false)
        error = container.decodeLenient(.error)
    }
}

enum CardTarget: Sendable, Hashable {
    case card(String)
    case home(String)

    var key: String {
        switch self {
        case let .card(id): "card:\(id)"
        case let .home(id): "home:\(id)"
        }
    }
}

enum CanvasValue: Encodable, Sendable, Equatable {
    case text(String)
    case list([String])

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()

        switch self {
        case let .text(value): try container.encode(value)
        case let .list(values): try container.encode(values)
        }
    }

    var text: String {
        if case let .text(value) = self {
            return value
        }

        return ""
    }

    var list: [String] {
        if case let .list(values) = self {
            return values
        }

        return []
    }
}

struct OpenedSheet: Decodable, Sendable, Hashable {
    var url: URL
    var payload: String
    var signature: String?
}
