import SwiftUI

struct IntegrationView: View {
    let store: MessengerStore
    let installID: Int
    let title: String

    @State private var screen: IntegrationScreen?
    @State private var loadError: KaraDeskError?
    @State private var browserURL: URL?

    var body: some View {
        ScrollView {
            if let components = screen?.components {
                CanvasView(components: components)
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 32)
            } else if let loadError, loadError.isRetryable, screen == nil {
                ErrorStateView(error: loadError, title: Strings.integrationLoadFailed) {
                    await load()
                }
                .padding(.top, 40)
            } else if screen != nil || loadError != nil {
                ContentUnavailableView(screen?.error ?? Strings.integrationUnavailable, systemImage: "exclamationmark.circle")
                    .padding(.top, 80)
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.top, 80)
            }
        }
        .refreshable {
            await load()
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .closeToolbar()
        .toolbar(.hidden, for: .tabBar)
        .environment(\.openURL, OpenURLAction { url in
            browserURL = url
            return .handled
        })
        .sheet(item: $browserURL) { url in
            SafariView(url: url).ignoresSafeArea()
        }
        .task {
            while !Task.isCancelled {
                await load()
                try? await Task.sleep(for: .seconds(60))
            }
        }
    }

    private func load() async {
        do {
            screen = try await store.integration(installID)
            loadError = nil
        } catch where !error.isCancelled {
            loadError = error
        } catch {
            return
        }
    }
}

struct CanvasView: View {
    let components: [CanvasComponent]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ForEach(Array(components.enumerated()), id: \.offset) { _, component in
                CanvasComponentView(component: component)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CanvasComponentView: View {
    let component: CanvasComponent
    @Environment(\.openURL) private var openURL

    var body: some View {
        switch component {
        case let .heading(text, subtitle, url, badge):
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(text)
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)

                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .onTapGesture {
                    if let url {
                        openURL(url)
                    }
                }

                if let badge {
                    CanvasBadgeView(badge: badge)
                }
            }
        case let .text(text, muted):
            Text(text)
                .font(muted ? .footnote : .subheadline)
                .foregroundStyle(muted ? .secondary : .primary)
        case let .rows(rows):
            VStack(spacing: 10) {
                ForEach(rows) { row in
                    HStack(alignment: .firstTextBaseline) {
                        Text(row.label)
                            .foregroundStyle(.secondary)
                        Spacer(minLength: 12)
                        Text(row.value)
                            .foregroundStyle(row.tone == .neutral ? .primary : row.tone.color)
                            .multilineTextAlignment(.trailing)
                    }
                    .font(.subheadline)
                }
            }
        case let .list(title, empty, items):
            VStack(alignment: .leading, spacing: 8) {
                if let title, !title.isEmpty {
                    Text(title.uppercased())
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)
                        .accessibilityAddTraits(.isHeader)
                }

                if items.isEmpty {
                    Text(empty ?? "")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                            if index > 0 {
                                Divider().padding(.leading, 16)
                            }

                            CanvasItemRow(item: item)
                        }
                    }
                    .card()
                }
            }
        case let .notice(text, tone):
            HStack(spacing: 10) {
                Circle()
                    .fill(tone.color)
                    .frame(width: 10, height: 10)
                    .accessibilityHidden(true)
                Text(text)
                    .font(.body.weight(.semibold))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(tone.color.opacity(tone == .neutral ? 0.12 : 0.14), in: .rect(cornerRadius: 16, style: .continuous))
        case .divider:
            Divider()
        case let .link(label, url):
            Button {
                openURL(url)
            } label: {
                HStack(spacing: 6) {
                    Text(label)
                    Image(systemName: "arrow.up.right")
                        .font(.footnote.weight(.semibold))
                }
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .buttonStyle(.plain)
            .card()
        }
    }
}

private struct CanvasItemRow: View {
    let item: CanvasComponent.Item
    @Environment(\.openURL) private var openURL

    var body: some View {
        let row = HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)

                if let subtitle = item.subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if let meta = item.meta, !meta.isEmpty {
                    Text(meta)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)

            if let badge = item.badge {
                CanvasBadgeView(badge: badge)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .contentShape(Rectangle())

        if let url = item.url {
            Button {
                openURL(url)
            } label: {
                row
            }
            .buttonStyle(.plain)
        } else {
            row
        }
    }
}

private struct CanvasBadgeView: View {
    let badge: CanvasBadge

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(badge.tone.color)
                .frame(width: 8, height: 8)
                .accessibilityHidden(true)
            Text(badge.label)
                .font(.caption.weight(.medium))
                .foregroundStyle(badge.tone == .neutral ? .secondary : badge.tone.color)
        }
        .fixedSize()
    }
}

extension CanvasTone {
    var color: Color {
        switch self {
        case .neutral: .secondary
        case .success: .green
        case .warning: .orange
        case .danger: .red
        case .info: .blue
        }
    }
}
