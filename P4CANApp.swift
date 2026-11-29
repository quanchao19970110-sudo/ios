import SwiftUI
import UIKit
import WebKit

@main
@MainActor
struct P4CANApp: App {
    var body: some Scene {
        WindowGroup { DashboardScreen() }
    }
}

@MainActor
struct DashboardScreen: View {
    @AppStorage("boardAddress") private var address = "192.168.4.1"
    @StateObject private var dashboard = BoardDashboard()
    @State private var showAddress = false
    @State private var draft = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("P4-CAN").font(.headline)
                    Text(dashboard.status)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    dashboard.load(address)
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .accessibilityLabel("重新连接")
                Button {
                    draft = address
                    showAddress = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("板子地址")
            }
            .font(.title3)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            Divider()
            ZStack {
                BoardWebView(webView: dashboard.webView)
                    .opacity(dashboard.problem == nil ? 1 : 0)
                    .accessibilityHidden(dashboard.problem != nil)
                if let problem = dashboard.problem {
                    ContentUnavailableView {
                        Label("连不上板子", systemImage: "wifi.slash")
                    } description: {
                        Text(problem)
                    } actions: {
                        Button("重新连接") { dashboard.load(address) }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
        }
        .onAppear { dashboard.load(address) }
        .sheet(isPresented: $showAddress) {
            NavigationStack {
                Form {
                    Section("板子地址") {
                        TextField("192.168.4.1", text: $draft)
                            .keyboardType(.numbersAndPunctuation)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        Text("先在 iPhone 的 Wi‑Fi 设置里连接 P4-CAN 热点，再返回 App。")
                        Button("恢复默认地址") { draft = "192.168.4.1" }
                    }
                }
                .navigationTitle("连接设置")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("取消") { showAddress = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("连接") {
                            address = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                            showAddress = false
                            dashboard.load(address)
                        }
                        .disabled(BoardDashboard.boardURL(draft) == nil)
                    }
                }
            }
        }
        .sheet(item: $dashboard.export) { file in
            ShareFile(url: file.url)
        }
    }
}

struct BoardWebView: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ view: WKWebView, context: Context) {}
}

struct ShareFile: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }
    func updateUIViewController(_ view: UIActivityViewController, context: Context) {}
}

