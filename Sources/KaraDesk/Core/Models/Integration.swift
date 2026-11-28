import Foundation

enum CanvasTone: String, Decodable, Sendable, Equatable {
    case neutral
    case success
    case warning
    case danger
    case info

    init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = CanvasTone(rawValue: raw) ?? .neutral
    }
}

struct CanvasBadge: Decodable, Sendable, Equatable {
    var label: String
    var tone: CanvasTone

    private enum CodingKeys: String, CodingKey {
        case label
        case tone
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        label = try container.decode(String.self, forKey: .label)
        tone = container.decode(.tone, default: .neutral)
    }
}

enum CanvasComponent: Decodable, Sendable, Equatable {
    case heading(text: String, subtitle: String?, url: URL?, badge: CanvasBadge?)
    case text(String, muted: Bool)
    case rows([Row])
    case list(title: String?, empty: String?, items: [Item])
    case notice(text: String, tone: CanvasTone)
    case divider
    case link(label: String, url: URL)

    struct Row: Decodable, Sendable, Equatable, Identifiable {
        var label: String
        var value: String
        var url: URL?
        var tone: CanvasTone

        var id: String { label }

        private enum CodingKeys: String, CodingKey {
            case label
            case value
            case url
            case tone
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            label = try container.decode(String.self, forKey: .label)
            value = container.decode(.value, default: "")
            url = container.decodeURL(.url)
            tone = container.decode(.tone, default: .neutral)
        }
    }

    struct Item: Decodable, Sendable, Equatable {
        var title: String
        var subtitle: String?
        var meta: String?
        var badge: CanvasBadge?
        var url: URL?

        private enum CodingKeys: String, CodingKey {
            case title
            case subtitle
            case meta
            case badge
            case url
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            title = try container.decode(String.self, forKey: .title)
            subtitle = container.decodeLenient(.subtitle)
            meta = container.decodeLenient(.meta)
            badge = container.decodeLenient(.badge)
            url = container.decodeURL(.url)
        }
    }

    private struct Action: Decodable {
        var type: String
        var url: String?
    }

    private enum CodingKeys: String, CodingKey {
        case type
        case text
        case subtitle
        case url
        case badge
        case style
        case rows
        case title
        case empty
        case items
        case tone
        case label
        case action
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)

        switch type {
        case "heading":
            self = .heading(
                text: try container.decode(String.self, forKey: .text),
                subtitle: container.decodeLenient(.subtitle),
                url: container.decodeURL(.url),
                badge: container.decodeLenient(.badge)
            )
        case "text":
            self = .text(
                try container.decode(String.self, forKey: .text),
                muted: container.decode(.style, default: "body") == "muted"
            )
        case "rows":
            self = .rows(container.decodeLossyArray(.rows))
        case "list":
            self = .list(
                title: container.decodeLenient(.title),
                empty: container.decodeLenient(.empty),
                items: container.decodeLossyArray(.items)
            )
        case "notice":
            self = .notice(
                text: try container.decode(String.self, forKey: .text),
                tone: container.decode(.tone, default: .neutral)
            )
        case "divider":
            self = .divider
        case "button":
            let action = try container.decode(Action.self, forKey: .action)

            guard action.type == "open_url", let raw = action.url, let url = URL(string: raw) else {
                throw DecodingError.dataCorruptedError(forKey: .action, in: container, debugDescription: "Unsupported action")
            }

            self = .link(label: try container.decode(String.self, forKey: .label), url: url)
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Unsupported component: \(type)")
        }
    }
}

struct IntegrationScreen: Decodable, Sendable, Equatable {
    var installId: Int
    var name: String
    var components: [CanvasComponent]?
    var error: String?

    private struct Canvas: Decodable {
        var components: [Lossy<CanvasComponent>]
    }

    private enum CodingKeys: String, CodingKey {
        case installId
        case name
        case canvas
        case error
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        installId = try container.decode(Int.self, forKey: .installId)
        name = container.decode(.name, default: "")
        components = (container.decodeLenient(.canvas) as Canvas?)?.components.compactMap(\.value)
        error = container.decodeLenient(.error)
    }
}
