import SwiftUI
import WebKit

struct SheetRoute: Hashable {
    var target: CardTarget
    var sheet: OpenedSheet
}

struct AppCardView: View {
    let store: MessengerStore
    let router: MessengerRouter
    let target: CardTarget
    var initial: AppCard?

    @State private var pending = false
    @State private var failure: String?
    @State private var loaded = false

    private var card: AppCard? {
        store.card(target) ?? initial
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let content = card?.content {
                CanvasView(
                    components: content.components,
                    pending: pending,
                    onSubmit: { id, values in submit(id, values) },
                    onSheet: { id, values in openSheet(id, values) }
                )
                .id(contentKey(content))
            } else if let card {
                Text(card.error ?? Strings.integrationUnavailable)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else if failure == nil {
                ProgressView()
                    .frame(maxWidth: .infinity)
            }

            if let failure {
                Text(failure)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
        .task {
            if let initial {
                store.seedCard(initial, for: target)
            }

            guard store.card(target) == nil, !loaded else {
                return
            }

            loaded = true

            do throws(KaraDeskError) {
                try await store.loadCard(target)
            } catch where !error.isCancelled {
                failure = Strings.integrationUnavailable
            } catch {
                return
            }
        }
    }

    private func contentKey(_ content: CanvasContent) -> String {
        String(describing: content).hashValue.description
    }

    private func submit(_ componentID: String, _ values: [String: CanvasValue]) {
        Task {
            pending = true
            failure = nil
            defer { pending = false }

            do throws(KaraDeskError) {
                try await store.submitCard(target, componentID: componentID, values: values)
            } catch where !error.isCancelled {
                failure = error.localizedDescription
            } catch {
                return
            }
        }
    }

    private func openSheet(_ componentID: String, _ values: [String: CanvasValue]) {
        Task {
            do throws(KaraDeskError) {
                let sheet = try await store.openSheet(target, componentID: componentID, values: values)
                router.push(.sheet(SheetRoute(target: target, sheet: sheet)))
            } catch where !error.isCancelled {
                failure = error.localizedDescription
            } catch {
                return
            }
        }
    }
}

struct CanvasView: View {
    let components: [CanvasComponent]
    var pending = false
    let onSubmit: (String, [String: CanvasValue]) -> Void
    var onSheet: ((String, [String: CanvasValue]) -> Void)?

    @State private var values: [String: CanvasValue]
    @Environment(\.openURL) private var openURL

    init(
        components: [CanvasComponent],
        pending: Bool = false,
        onSubmit: @escaping (String, [String: CanvasValue]) -> Void,
        onSheet: ((String, [String: CanvasValue]) -> Void)? = nil
    ) {
        self.components = components
        self.pending = pending
        self.onSubmit = onSubmit
        self.onSheet = onSheet
        _values = State(initialValue: Self.initialValues(components))
    }

    static func initialValues(_ components: [CanvasComponent]) -> [String: CanvasValue] {
        var values: [String: CanvasValue] = [:]

        for component in components {
            switch component {
            case let .input(input):
                values[input.id] = .text(input.value)
            case let .textarea(textarea):
                values[textarea.id] = .text(textarea.value)
            case let .dropdown(choice):
                values[choice.id] = .text(choice.value.first ?? choice.options.first { !$0.disabled }?.id ?? "")
            case let .singleSelect(choice):
                values[choice.id] = .text(choice.value.first ?? "")
            case let .checkbox(choice):
                values[choice.id] = .list(choice.value)
            default:
                break
            }
        }

        return values
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(components.enumerated()), id: \.offset) { _, component in
                block(component)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func run(_ id: String, _ action: CanvasAction, with next: [String: CanvasValue]? = nil) {
        guard !pending else {
            return
        }

        switch action {
        case let .url(url):
            openURL(url)
        case let .sheet(url):
            if let onSheet {
                onSheet(id, next ?? values)
            } else {
                openURL(url)
            }
        case .submit:
            onSubmit(id, next ?? values)
        }
    }

    private func binding(_ id: String) -> Binding<String> {
        Binding(get: { values[id]?.text ?? "" }, set: { values[id] = .text($0) })
    }

    @ViewBuilder
    private func block(_ component: CanvasComponent) -> some View {
        switch component {
        case let .text(text):
            textBlock(text)
        case let .image(image):
            imageBlock(image)
        case let .dataTable(fields):
            VStack(spacing: 6) {
                ForEach(Array(fields.enumerated()), id: \.offset) { _, field in
                    HStack(alignment: .firstTextBaseline) {
                        Text(field.field).foregroundStyle(.secondary)
                        Spacer(minLength: 12)
                        Text(field.value).multilineTextAlignment(.trailing)
                    }
                    .font(.subheadline)
                }
            }
            .padding(.bottom, 10)
        case let .list(items, disabled):
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    if index > 0 {
                        Divider()
                    }

                    listRow(item, disabled: disabled)
                }
            }
            .padding(.bottom, 10)
        case let .divider(compact):
            Divider().padding(.bottom, compact ? 0 : 10)
        case let .spacer(size):
            Color.clear.frame(height: size.points)
        case let .button(button):
            buttonBlock(button)
        case let .input(input):
            inputBlock(input)
        case let .textarea(textarea):
            fieldLabel(textarea.label) {
                TextField(textarea.placeholder ?? "", text: binding(textarea.id), axis: .vertical)
                    .lineLimit(3 ... 8)
                    .padding(10)
                    .background(Color(uiColor: .secondarySystemBackground), in: .rect(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(textarea.error ? Color.red : Color.clear))
                    .disabled(textarea.disabled || pending)
            }
        case let .dropdown(choice):
            fieldLabel(choice.label) {
                Picker(choice.label ?? "", selection: binding(choice.id)) {
                    ForEach(choice.options) { option in
                        Text(option.text).tag(option.id)
                    }
                }
                .pickerStyle(.menu)
                .disabled(choice.disabled || choice.saveState == .saved || pending)
            }
        case let .singleSelect(choice):
            fieldLabel(choice.label) {
                FlowLayout(spacing: 8) {
                    ForEach(choice.options) { option in
                        let selected = values[choice.id]?.text == option.id

                        Button {
                            values[choice.id] = .text(option.id)

                            if let action = choice.action {
                                var next = values
                                next[choice.id] = .text(option.id)
                                run(choice.id, action, with: next)
                            }
                        } label: {
                            Text(option.text)
                                .font(.subheadline)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .foregroundStyle(selected ? Color.white : Color.primary)
                                .background(selected ? Color.accentColor : Color(uiColor: .secondarySystemBackground), in: .capsule)
                        }
                        .buttonStyle(.plain)
                        .disabled(choice.disabled || option.disabled || choice.saveState == .saved || pending)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
            }
        case let .checkbox(choice):
            fieldLabel(choice.label) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(choice.options) { option in
                        let current = values[choice.id]?.list ?? []
                        let checked = current.contains(option.id)

                        Button {
                            values[choice.id] = .list(checked ? current.filter { $0 != option.id } : current + [option.id])
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: checked ? "checkmark.square.fill" : "square")
                                    .foregroundStyle(checked ? Color.accentColor : Color.secondary)
                                Text(option.text).foregroundStyle(.primary)
                            }
                            .font(.subheadline)
                        }
                        .buttonStyle(.plain)
                        .disabled(choice.disabled || option.disabled || choice.saveState == .saved || pending)
                        .accessibilityAddTraits(checked ? .isSelected : [])
                    }
                }
            }
        }
    }

    private func horizontal(_ align: CanvasComponent.Alignment) -> HorizontalAlignment {
        switch align {
        case .center: .center
        case .right: .trailing
        default: .leading
        }
    }

    private func textAlignment(_ align: CanvasComponent.Alignment) -> TextAlignment {
        switch align {
        case .center: .center
        case .right: .trailing
        default: .leading
        }
    }

    private func frameAlignment(_ align: CanvasComponent.Alignment) -> Alignment {
        switch align {
        case .center: .center
        case .right: .trailing
        default: .leading
        }
    }

    @ViewBuilder
    private func textBlock(_ text: CanvasComponent.Text) -> some View {
        let view = Text(Formatting.markdown(text.text))
            .multilineTextAlignment(textAlignment(text.align))
            .frame(maxWidth: .infinity, alignment: frameAlignment(text.align))
            .padding(.bottom, text.compact ? 0 : 10)

        switch text.style {
        case .header:
            view.font(.headline)
        case .muted:
            view.font(.footnote).foregroundStyle(.secondary)
        case .error:
            view.font(.subheadline).foregroundStyle(.red)
        case .paragraph:
            view.font(.subheadline)
        }
    }

    private func imageBlock(_ image: CanvasComponent.Image) -> some View {
        let picture = AsyncImage(url: image.url) { loaded in
            loaded.resizable().scaledToFit()
        } placeholder: {
            Color(uiColor: .secondarySystemBackground)
        }
        .frame(maxWidth: image.align == .fullWidth ? .infinity : image.width)
        .aspectRatio(image.width / max(image.height, 1), contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: image.rounded ? 12 : 0))

        return Group {
            if let link = image.link {
                Button { openURL(link) } label: { picture }.buttonStyle(.plain)
            } else {
                picture
            }
        }
        .frame(maxWidth: .infinity, alignment: frameAlignment(image.align))
        .padding(.bottom, image.compact ? 0 : 10)
    }

    @ViewBuilder
    private func listRow(_ item: CanvasListItem, disabled listDisabled: Bool) -> some View {
        let disabled = listDisabled || item.disabled || pending
        let row = HStack(spacing: 12) {
            if let image = item.image {
                AsyncImage(url: image) { loaded in
                    loaded.resizable().scaledToFill()
                } placeholder: {
                    Color.clear
                }
                .frame(width: item.imageWidth ?? 32, height: item.imageHeight ?? 32)
                .clipShape(RoundedRectangle(cornerRadius: item.roundedImage ? (item.imageWidth ?? 32) / 2 : 6))
                .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                if let subtitle = item.subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)

            if let tertiary = item.tertiaryText, !tertiary.isEmpty {
                Text(tertiary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if case .url = item.action {
                Image(systemName: "arrow.up.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            } else if item.action != nil {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())

        if let action = item.action, !disabled {
            Button { run(item.id, action) } label: { row }
                .buttonStyle(.plain)
        } else {
            row.opacity(disabled && item.action != nil ? 0.5 : 1)
        }
    }

    @ViewBuilder
    private func buttonBlock(_ button: CanvasComponent.Button) -> some View {
        let disabled = button.disabled || pending
        let label = HStack(spacing: 6) {
            Text(button.label)

            if case .submit = button.action {
                EmptyView()
            } else {
                Image(systemName: "arrow.up.right").font(.caption.weight(.semibold))
            }
        }

        switch button.style {
        case .primary:
            Button { run(button.id, button.action) } label: {
                label.frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(disabled)
            .padding(.bottom, 8)
        case .secondary:
            Button { run(button.id, button.action) } label: {
                label.frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(disabled)
            .padding(.bottom, 8)
        case .link:
            Button { run(button.id, button.action) } label: { label }
                .buttonStyle(.plain)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .disabled(disabled)
                .padding(.bottom, 8)
        }
    }

    private func inputBlock(_ input: CanvasComponent.Input) -> some View {
        let saved = input.saveState == .saved

        return fieldLabel(input.label) {
            HStack(spacing: 8) {
                TextField(input.placeholder ?? "", text: binding(input.id))
                    .textFieldStyle(.plain)
                    .padding(10)
                    .background(Color(uiColor: .secondarySystemBackground), in: .rect(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(input.saveState == .failed ? Color.red : Color.clear))
                    .submitLabel(input.action == nil ? .done : .go)
                    .onSubmit {
                        if let action = input.action {
                            run(input.id, action)
                        }
                    }

                if let action = input.action {
                    Button { run(input.id, action) } label: {
                        Image(systemName: saved ? "checkmark" : "arrow.right")
                            .font(.body.weight(.semibold))
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel(Strings.send)
                }
            }
            .disabled(input.disabled || saved || pending)
        }
    }

    private func fieldLabel(_ label: String?, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let label, !label.isEmpty {
                Text(label)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            content()
        }
        .padding(.bottom, 10)
    }
}

struct SheetView: View {
    let store: MessengerStore
    let router: MessengerRouter
    let route: SheetRoute

    @State private var title = ""
    @State private var failure: String?

    var body: some View {
        SheetWebView(sheet: route.sheet) { message in
            handle(message)
        }
        .ignoresSafeArea(edges: .bottom)
        .overlay(alignment: .bottom) {
            if let failure {
                Text(failure)
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .padding(10)
                    .background(.red, in: .rect(cornerRadius: 10))
                    .padding()
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .closeToolbar()
        .toolbar(.hidden, for: .tabBar)
    }

    private func close() {
        let path = router.path(for: router.tab)

        if !path.wrappedValue.isEmpty {
            path.wrappedValue.removeLast()
        }
    }

    private func handle(_ message: SheetMessage) {
        switch message {
        case let .title(text):
            title = String(text.prefix(80))
        case .close:
            close()
        case let .submit(values):
            Task {
                do throws(KaraDeskError) {
                    try await store.submitSheet(route.target, values: values)
                    close()
                } catch where !error.isCancelled {
                    failure = error.localizedDescription
                } catch {
                    return
                }
            }
        }
    }
}

enum SheetMessage {
    case submit([String: JSONValue])
    case close
    case title(String)
}

private struct SheetWebView: UIViewRepresentable {
    let sheet: OpenedSheet
    let onMessage: (SheetMessage) -> Void

    private static let bridge = """
    (function () {
      var send = function (message) { window.webkit.messageHandlers.karadesk.postMessage(message); };
      window.KaraDeskSheet = {
        submitSheet: function (values) { send({ action: "submit", values: values || {} }); },
        closeSheet: function () { send({ action: "close" }); },
        setTitle: function (title) { send({ action: "title", title: String(title || "") }); }
      };
    })();
    """

    func makeCoordinator() -> Coordinator {
        Coordinator(onMessage: onMessage)
    }

    func makeUIView(context: Context) -> WKWebView {
        let controller = WKUserContentController()
        controller.addUserScript(WKUserScript(source: Self.bridge, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        controller.add(context.coordinator, name: "karadesk")

        let configuration = WKWebViewConfiguration()
        configuration.userContentController = controller
        configuration.websiteDataStore = .nonPersistent()

        let webView = WKWebView(frame: .zero, configuration: configuration)
        var request = URLRequest(url: sheet.url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = Self.form(["payload": sheet.payload, "signature": sheet.signature ?? ""]).data(using: .utf8)
        webView.load(request)

        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.onMessage = onMessage
    }

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "karadesk")
    }

    private static func form(_ fields: [String: String]) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")

        return fields
            .map { key, value in "\(key)=\(value.addingPercentEncoding(withAllowedCharacters: allowed) ?? "")" }
            .joined(separator: "&")
    }

    final class Coordinator: NSObject, WKScriptMessageHandler {
        var onMessage: (SheetMessage) -> Void

        init(onMessage: @escaping (SheetMessage) -> Void) {
            self.onMessage = onMessage
        }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.frameInfo.isMainFrame, let body = message.body as? [String: Any], let action = body["action"] as? String else {
                return
            }

            switch action {
            case "submit":
                let values = (body["values"] as? [String: Any]).map(Self.json) ?? [:]
                onMessage(.submit(values))
            case "close":
                onMessage(.close)
            case "title":
                onMessage(.title(body["title"] as? String ?? ""))
            default:
                break
            }
        }

        private static func json(_ object: [String: Any]) -> [String: JSONValue] {
            object.mapValues(value)
        }

        private static func value(_ raw: Any) -> JSONValue {
            switch raw {
            case let number as NSNumber where CFGetTypeID(number) == CFBooleanGetTypeID():
                return .bool(number.boolValue)
            case let number as NSNumber:
                return .number(number.doubleValue)
            case let string as String:
                return .string(string)
            case let dictionary as [String: Any]:
                return .object(dictionary.mapValues(value))
            case let array as [Any]:
                return .array(array.map(value))
            default:
                return .null
            }
        }
    }
}
