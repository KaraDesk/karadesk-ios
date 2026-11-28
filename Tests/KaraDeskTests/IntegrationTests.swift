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
              "integration": { "install_id": 7, "integration_key": "statuspage", "name": "Statuspage" },
              "card_id": "card_1",
              "content": { "components": [
                { "type": "list", "items": [{ "type": "item", "id": "status", "title": "Status: All Systems Operational",
                  "subtitle": "Updated Nov 27", "image": "https://static.example.com/ok.png", "image_width": 32, "image_height": 32,
                  "action": { "type": "sheet", "url": "https://static.example.com/sheets/statuspage" } }] }
              ] } },
            { "id": "s2", "type": "integration", "title": "Broken" }
          ] } }
        """
        let boot = try Fixtures.decode(BootResponse.self, json)

        #expect(boot.settings.homeCards.map(\.id) == ["s1"])

        guard case let .integration(card) = boot.settings.homeCards[0],
              case let .list(items, _)? = card.card.content?.components.first
        else {
            Issue.record("Expected an integration card with a list")
            return
        }

        #expect(card.installID == 7)
        #expect(card.title == "Statuspage")
        #expect(card.card.cardId == "card_1")
        #expect(items.first?.title == "Status: All Systems Operational")
        #expect(items.first?.imageWidth == 32)
        #expect(items.first?.action == .sheet(URL(string: "https://static.example.com/sheets/statuspage")!))
    }

    @Test func everyComponentDecodes() throws {
        let json = """
        { "install_id": 1, "integration_key": "dev", "name": "Dev", "card_id": "card_9", "completed": false, "error": null,
          "content": { "components": [
            { "type": "text", "text": "**Hello**", "style": "header", "align": "center", "bottom_margin": "none" },
            { "type": "image", "url": "https://cdn.example.com/a.png", "width": 120, "height": 60, "rounded": true,
              "action": { "type": "url", "url": "https://example.com" } },
            { "type": "data-table", "items": [{ "type": "field-value", "field": "Plan", "value": "Team" }] },
            { "type": "list", "items": [{ "type": "item", "id": "a", "title": "A", "action": { "type": "submit" } }] },
            { "type": "divider" },
            { "type": "spacer", "size": "l" },
            { "type": "button", "id": "go", "label": "Go", "style": "secondary", "action": { "type": "submit" } },
            { "type": "input", "id": "email", "label": "Email", "value": "a@b.co", "save_state": "saved",
              "action": { "type": "submit" } },
            { "type": "textarea", "id": "notes", "error": true },
            { "type": "dropdown", "id": "plan", "options": [{ "type": "option", "id": "p1", "text": "One" },
              { "type": "option", "id": "p2", "text": "Two" }], "value": "p2" },
            { "type": "single-select", "id": "size", "options": [{ "type": "option", "id": "s", "text": "S" }],
              "action": { "type": "submit" } },
            { "type": "checkbox", "id": "topics", "option": [{ "type": "option", "id": "t1", "text": "One" }], "value": ["t1"] },
            { "type": "marquee", "text": "nope" },
            { "type": "button", "id": "bad", "label": "Bad", "action": { "type": "url", "url": "javascript:alert(1)" } },
            { "type": "image", "url": "http://insecure.example.com/a.png", "width": 10, "height": 10 }
          ] } }
        """
        let card = try Fixtures.decode(AppCard.self, json)
        let components = try #require(card.content?.components)

        #expect(components.count == 12)

        guard case let .text(text) = components[0],
              case let .image(image) = components[1],
              case let .input(input) = components[7],
              case let .dropdown(dropdown) = components[9],
              case let .singleSelect(select) = components[10],
              case let .checkbox(checkbox) = components[11]
        else {
            Issue.record("Unexpected component order")
            return
        }

        #expect(text.style == .header && text.align == .center && text.compact)
        #expect(image.rounded && image.link?.host() == "example.com")
        #expect(input.saveState == .saved && input.action == .submit)
        #expect(dropdown.value == ["p2"] && dropdown.options.count == 2)
        #expect(select.action == .submit)
        #expect(checkbox.value == ["t1"] && checkbox.options.first?.text == "One")
        #expect(CanvasView.initialValues(components)["plan"] == .text("p2"))
        #expect(CanvasView.initialValues(components)["topics"] == .list(["t1"]))
    }

    @Test func cardRequestsEncodeTheirTarget() throws {
        let request = CardRequest(target: .home("status"), componentId: "go", inputValues: ["size": .text("l"), "topics": .list(["a"])])
        let json = try #require(String(data: try Coding.encoder().encode(request), encoding: .utf8))

        #expect(json.contains(#""home_card_id":"status""#))
        #expect(json.contains(#""component_id":"go""#))
        #expect(json.contains(#""topics":["a"]"#))
        #expect(!json.contains(#""card_id":null"#))
    }

    @Test func appComponentsInMessages() throws {
        let json = """
        { "id": "app", "type": "app", "card_id": "card_5", "install_id": 3, "name": "Statuspage", "fallback_text": "Statuspage card" }
        """
        let component = try Fixtures.decode(MessageComponent.self, json)

        guard case let .app(app) = component.content else {
            Issue.record("Expected an app component")
            return
        }

        #expect(app.cardID == "card_5")
        #expect(component.isRenderable)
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
