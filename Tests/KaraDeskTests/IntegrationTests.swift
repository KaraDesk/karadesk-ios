import Foundation
import Testing
@testable import KaraDesk

@Suite("Integrations")
struct IntegrationTests {
    @Test func integrationHomeCard() throws {
        let json = """
        { "token": "t", "expires_at": "2026-11-20T10:00:00Z", "app": { "id": "a", "name": "A" },
          "space": { "name": "S" },
          "settings": { "home_cards": [
            { "id": "s1", "type": "integration", "install_id": 7, "title": "",
              "integration": { "install_id": 7, "integration_key": "statuspage", "name": "Statuspage", "icon_url": null },
              "summary": { "title": "Partial System Outage", "subtitle": "Sign in is failing", "tone": "danger" } },
            { "id": "s2", "type": "integration", "install_id": 8, "title": "System status",
              "integration": { "install_id": 8, "integration_key": "statuspage", "name": "Statuspage" },
              "summary": null },
            { "id": "s3", "type": "integration", "title": "Broken" }
          ] } }
        """
        let boot = try Fixtures.decode(BootResponse.self, json)

        #expect(boot.settings.homeCards.map(\.id) == ["s1", "s2"])

        guard case let .integration(first) = boot.settings.homeCards[0],
              case let .integration(second) = boot.settings.homeCards[1]
        else {
            Issue.record("Expected integration cards")
            return
        }

        #expect(first.installID == 7)
        #expect(first.title == "Statuspage")
        #expect(first.summary == .init(title: "Partial System Outage", subtitle: "Sign in is failing", tone: .danger))
        #expect(second.title == "System status")
        #expect(second.summary == nil)
    }

    @Test func integrationScreenSkipsWhatItCannotRender() throws {
        let json = """
        { "install_id": 7, "integration_key": "statuspage", "name": "Statuspage", "icon_url": null, "error": null,
          "canvas": { "components": [
            { "type": "notice", "tone": "warning", "text": "Degraded Performance" },
            { "type": "list", "title": "Components", "items": [
              { "title": "API", "subtitle": null, "badge": { "label": "Degraded", "tone": "warning" } },
              { "title": "Dashboard", "badge": { "label": "Operational", "tone": "sparkly" } }
            ] },
            { "type": "input", "id": "query" },
            { "type": "button", "label": "Search", "action": { "type": "submit", "id": "search" } },
            { "type": "rows", "rows": [{ "label": "Region", "value": "US" }] },
            { "type": "divider" },
            { "type": "text", "text": "Updated just now", "style": "muted" },
            { "type": "button", "label": "View full status page", "style": "secondary", "action": { "type": "open_url", "url": "https://status.example.com" } }
          ] } }
        """
        let screen = try Fixtures.decode(IntegrationScreen.self, json)
        let components = try #require(screen.components)

        #expect(components.count == 6)
        #expect(components.first == .notice(text: "Degraded Performance", tone: .warning))

        guard case let .list(title, _, items) = components[1] else {
            Issue.record("Expected a list")
            return
        }

        #expect(title == "Components")
        #expect(items.map(\.badge?.tone) == [.warning, .neutral])
        #expect(components.last == .link(label: "View full status page", url: URL(string: "https://status.example.com")!))
    }

    @Test func unavailableIntegrationScreen() throws {
        let json = """
        { "install_id": 7, "name": "Statuspage", "canvas": null, "error": "Statuspage isn't available right now." }
        """
        let screen = try Fixtures.decode(IntegrationScreen.self, json)

        #expect(screen.components == nil)
        #expect(screen.error == "Statuspage isn't available right now.")
    }

    @Test func componentsCanHideTheComposer() throws {
        let json = """
        { "id": "c1", "type": "buttons", "prompt": "Pick one", "composer": "hidden",
          "buttons": [{ "id": "b1", "label": "Billing" }] }
        """
        let hidden = try Fixtures.decode(MessageComponent.self, json)
        let shown = try Fixtures.decode(MessageComponent.self, json.replacingOccurrences(of: #""composer": "hidden","#, with: ""))

        #expect(hidden.hidesComposer)
        #expect(shown.hidesComposer == false)
    }
}
