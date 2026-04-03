import AppKit
import SwiftUI

struct ContentView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationSplitView {
            List(SidebarItem.allCases, selection: sidebarSelection) { item in
                Label(item.title(language: model.settings.language), systemImage: item.systemImage)
                    .tag(item)
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 200)
        } detail: {
            VStack(spacing: 0) {
                DiagnosticsBanner()
                switch model.selectedSidebar {
                case .processes:
                    ProcessesView()
                case .logs:
                    LogsView()
                case .settings:
                    SettingsView()
                }
            }
        }
        .onAppear {
            DockVisibilityController.mainWindowDidAppear()
        }
        .onDisappear {
            DockVisibilityController.mainWindowDidDisappear()
        }
    }

    private var sidebarSelection: Binding<SidebarItem?> {
        Binding(
            get: { model.selectedSidebar },
            set: { newValue in
                if let newValue {
                    model.selectedSidebar = newValue
                }
            }
        )
    }
}

@MainActor
private enum DockVisibilityController {
    private static let mainWindowTitle = "PM2GUI"

    static func mainWindowDidAppear() {
        NSApp.setActivationPolicy(.regular)
    }

    static func mainWindowDidDisappear() {
        DispatchQueue.main.async {
            let hasVisibleMainWindow = NSApp.windows.contains { window in
                window.title == mainWindowTitle && window.isVisible && !window.isMiniaturized
            }

            if !hasVisibleMainWindow {
                NSApp.setActivationPolicy(.accessory)
            }
        }
    }
}

private struct DiagnosticsBanner: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let feedback = model.bannerFeedback {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: feedback.kind.iconName)
                    .foregroundStyle(feedback.kind.tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text(feedback.title)
                        .font(.subheadline.weight(.semibold))
                    Text(feedback.message)
                        .font(.subheadline)
                }
                Spacer()
                if feedback.kind == .warning {
                    Button(model.l10n.refresh) {
                        Task {
                            await model.refreshAll()
                        }
                    }
                }
                if model.feedback != nil {
                    Button {
                        model.clearFeedback()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption.weight(.bold))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(feedback.kind.background)
        }
    }
}
