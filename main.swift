// SPDX-License-Identifier: AGPL-3.0-only
import AppKit
import ServiceManagement
import SwiftUI

struct Limit: Codable {
  let label: String
  let pct: Double
  let reset: Double?
  var expired: Bool {
    if let reset { return reset <= Date().timeIntervalSince1970 }
    return false
  }
  var value: String { expired ? "—" : "\(Int(pct.rounded()))%" }
  var resetLine: String {
    guard let reset else { return "Orario di reset non disponibile" }
    let date = Date(timeIntervalSince1970: reset.rounded())
    let f = DateFormatter()
    f.locale = Locale(identifier: "it_IT")
    f.dateFormat =
      Calendar.current.isDateInToday(date) ? "'oggi alle' HH:mm" : "EEE d MMM 'alle' HH:mm"
    let m = max(0, Int(ceil(date.timeIntervalSinceNow / 60)))
    let delta =
      m >= 1440 ? "\(m/1440) g \(m%1440/60) h" : (m >= 60 ? "\(m/60) h \(m%60) min" : "\(m) min")
    return expired
      ? "Reset trascorso · in attesa di dati" : "Reset \(f.string(from:date))  ·  tra \(delta)"
  }
}
struct Usage: Codable {
  let plan: String
  let rows: [Limit]
  let stamp: Double
  let credits: Double?
  var weekly: Limit? { rows.first { $0.label == "Settimana" } }
  var old: Bool { Date().timeIntervalSince1970 - stamp > 900 }
  var time: String {
    let f = DateFormatter()
    f.dateFormat = old ? "dd/MM HH:mm" : "HH:mm"
    return f.string(from: Date(timeIntervalSince1970: stamp))
  }
}
struct Payload: Codable {
  var claude: Usage?
  var codex: Usage?
}
let clay = Color(red: 0.94, green: 0.54, blue: 0.39)
let mint = Color(red: 0.35, green: 0.84, blue: 0.72)
let dim = Color.white.opacity(0.62)
let bg = Color(red: 0.085, green: 0.099, blue: 0.118)
final class Model: ObservableObject {
  @Published var data = Payload()
  @Published var busy = false
  @Published var failures = Set<String>()
  @Published var login = SMAppService.mainApp.status == .enabled
  @Published var notice = ""
  @Published var tick = 0
  var update: (() -> Void)?
  // Render documentation with synthetic values, even on a signed-in Mac.
  func fetch() {
    if CommandLine.arguments.contains("--preview") {
      let t = Date().timeIntervalSince1970
      data = Payload(
        claude: Usage(
          plan: "Max",
          rows: [
            Limit(label: "Sessione · 5 ore", pct: 18, reset: t + 5400),
            Limit(label: "Settimana", pct: 42, reset: t + 360000),
            Limit(label: "Settimana · Fable", pct: 9, reset: t + 360000),
          ], stamp: t, credits: nil),
        codex: Usage(
          plan: "Plus",
          rows: [
            Limit(label: "Settimana", pct: 68, reset: t + 201600)
          ], stamp: t, credits: 1200)
      )
      update?()
      return
    }
    if busy { return }
    busy = true
    DispatchQueue.global(qos: .utility).async {
      let proc = Process()
      let pipe = Pipe()
      proc.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
      proc.arguments = [Bundle.main.path(forResource: "read", ofType: "py") ?? "read.py"]
      proc.standardOutput = pipe
      proc.standardError = FileHandle.nullDevice
      var value: Payload?
      do {
        try proc.run()
        let bytes = pipe.fileHandleForReading.readDataToEndOfFile()
        proc.waitUntilExit()
        value = try JSONDecoder().decode(Payload.self, from: bytes)
      } catch {}
      let result = value
      DispatchQueue.main.async {
        self.failures = []
        if let c = result?.claude {
          self.data.claude = c
        } else {
          self.failures.insert("Claude Code")
        }
        if let c = result?.codex { self.data.codex = c } else { self.failures.insert("Codex") }
        self.busy = false
        self.update?()
      }
    }
  }
}
struct Panel: View {
  @ObservedObject var model: Model
  func section(_ name: String, _ info: Usage?, _ accent: Color, _ icon: String, _ url: String)
    -> some View
  {
    VStack(alignment: .leading, spacing: 14) {
      HStack(spacing: 8) {
        Image(systemName: icon).foregroundStyle(accent).font(.system(size: 17, weight: .semibold))
        Text(name).font(.system(size: 15, weight: .semibold))
        if let s = info?.plan, !s.isEmpty {
          Text(s).font(.system(size: 10, weight: .medium)).padding(.horizontal, 6).padding(
            .vertical, 3
          ).background(.white.opacity(0.09), in: Capsule()).foregroundStyle(dim)
        }
        Spacer()
        if let info { Text(info.time).font(.system(size: 11)).foregroundStyle(dim) }
        Button {
          NSWorkspace.shared.open(URL(string: url)!)
        } label: {
          Image(systemName: "arrow.up.right.square").font(.system(size: 14)).foregroundStyle(dim)
        }.help("Apri la pagina di utilizzo")
      }
      if let info {
        ForEach(info.rows, id: \.label) { row in
          VStack(alignment: .leading, spacing: 5) {
            HStack {
              Text(row.label).font(.system(size: 12, weight: .medium))
              Spacer()
              Text(row.value).font(.system(size: 13, weight: .semibold).monospacedDigit())
            }
            GeometryReader { g in
              Capsule().fill(.white.opacity(0.11)).overlay(alignment: .leading) {
                Capsule().fill(row.pct >= 90 ? Color.red : (row.pct >= 75 ? Color.orange : accent))
                  .frame(width: g.size.width * max(0, min(1, row.expired ? 0 : row.pct / 100)))
              }
            }.frame(height: 5)
            Text(row.resetLine).foregroundStyle(dim).font(.system(size: 11))
          }
        }
        if let credits = info.credits {
          HStack {
            Text("Crediti disponibili").foregroundStyle(dim)
            Spacer()
            Text(
              credits.formatted(
                .number.locale(Locale(identifier: "it_IT")).precision(.fractionLength(0)))
            ).monospacedDigit()
          }.font(.system(size: 12))
        }
      }
      if model.failures.contains(name) || info?.old == true {
        Text(
          info == nil ? "Dati non disponibili" : "Ultima lettura disponibile · dati non aggiornati"
        ).font(.caption).foregroundStyle(.orange)
      } else if info == nil {
        Text("Lettura in corso…").foregroundStyle(dim)
      }
    }.padding(16).background(.white.opacity(0.048), in: RoundedRectangle(cornerRadius: 14))
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text("Utilizzo").font(.system(size: 18, weight: .bold))
        Spacer()
        Text("Ogni 3 min").font(.system(size: 11)).foregroundStyle(dim)
        Button {
          model.fetch()
        } label: {
          Image(systemName: "arrow.clockwise").font(.system(size: 14, weight: .medium)).frame(
            width: 26, height: 24)
        }.disabled(model.busy).help("Aggiorna ora")
      }.padding(.horizontal, 5)
      section(
        "Claude Code", model.data.claude, clay, "asterisk", "https://claude.ai/settings/usage")
      section(
        "Codex", model.data.codex, mint, "terminal", "https://chatgpt.com/codex/settings/usage")
      if !model.notice.isEmpty { Text(model.notice).font(.caption).foregroundStyle(.orange) }
      HStack {
        Toggle(
          "Apri al login",
          isOn: Binding(
            get: { model.login },
            set: { yes in
              do {
                if yes {
                  try SMAppService.mainApp.register()
                } else {
                  try SMAppService.mainApp.unregister()
                }
                model.login = SMAppService.mainApp.status == .enabled
                model.notice = yes && !model.login ? "Autorizza l’avvio in Elementi login." : ""
              } catch { model.notice = "Verifica Elementi login in Impostazioni di Sistema." }
            })
        ).toggleStyle(.switch).controlSize(.mini)
        Spacer()
        Button("Esci") { NSApplication.shared.terminate(nil) }
      }.font(.system(size: 12)).foregroundStyle(dim).padding(.horizontal, 6).padding(.vertical, 3)
    }.padding(13).frame(width: 348).background(bg).foregroundStyle(.white).buttonStyle(.plain)
      .preferredColorScheme(.dark)
  }
}
final class Controller: NSObject, NSApplicationDelegate {
  let model = Model()
  let pop = NSPopover()
  var item: NSStatusItem!
  var host: NSHostingController<Panel>!
  func applicationDidFinishLaunching(_ notification: Notification) {
    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.button?.target = self
    item.button?.action = #selector(toggle)
    host = NSHostingController(rootView: Panel(model: model))
    host.sizingOptions = [.preferredContentSize]
    pop.contentViewController = host
    pop.behavior = .transient
    pop.appearance = NSAppearance(named: .darkAqua)
    model.update = { [weak self] in self?.render() }
    render()
    model.fetch()
    Timer.scheduledTimer(withTimeInterval: 180, repeats: true) { [weak self] _ in
      self?.model.fetch()
    }
    Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
      self?.model.tick += 1
      self?.render()
    }
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(wake), name: NSWorkspace.didWakeNotification, object: nil)
  }
  @objc func wake() { model.fetch() }
  func render() {
    let title = NSMutableAttributedString()
    for (name, u, icon, color) in [
      ("Claude Code", model.data.claude, "asterisk", clay),
      ("Codex", model.data.codex, "terminal", mint),
    ] {
      let stale = u?.old == true || model.failures.contains(name)
      let percent = u?.weekly?.pct ?? 0
      let tint: NSColor =
        stale
        ? .secondaryLabelColor
        : percent >= 90 ? .systemRed : percent >= 75 ? .systemOrange : NSColor(color)
      if title.length > 0 { title.append(NSAttributedString(string: "  ")) }
      let img = NSImage(systemSymbolName: icon, accessibilityDescription: name)!
        .withSymbolConfiguration(
          .init(pointSize: 12, weight: .bold).applying(.init(paletteColors: [tint])))!
      let a = NSTextAttachment()
      a.image = img
      a.bounds = NSRect(x: 0, y: -2, width: img.size.width, height: img.size.height)
      title.append(NSAttributedString(attachment: a))
      let v = u?.weekly?.value ?? "—"
      title.append(
        NSAttributedString(
          string: " " + v + (stale ? "·" : ""),
          attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: NSColor.labelColor,
          ]))
    }
    item.button?.attributedTitle = title
    item.button?.toolTip = "Utilizzo settimanale · Claude Code e Codex"
    if CommandLine.arguments.contains("--preview") && !model.busy && model.data.codex != nil {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
        if let button = self.item.button,
          let pic = button.bitmapImageRepForCachingDisplay(in: button.bounds)
        {
          button.cacheDisplay(in: button.bounds, to: pic)
          try? pic.representation(using: .png, properties: [:])?.write(
            to: URL(fileURLWithPath: "docs/menu.png"))
        }
        let view = NSHostingView(rootView: Panel(model: self.model))
        view.setFrameSize(view.fittingSize)
        view.layoutSubtreeIfNeeded()
        if let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
          view.cacheDisplay(in: view.bounds, to: bitmap)
          try? bitmap.representation(using: .png, properties: [:])?.write(
            to: URL(fileURLWithPath: "docs/panel.png"))
        }
        NSApp.terminate(nil)
      }
    }
  }
  @objc func toggle() {
    if pop.isShown {
      pop.performClose(nil)
      return
    }
    if let b = item.button {
      model.tick += 1
      pop.contentSize = host.view.fittingSize
      pop.show(relativeTo: b.bounds, of: b, preferredEdge: .minY)
      NSApp.activate(ignoringOtherApps: true)
    }
  }
}
let app = NSApplication.shared
let delegate = Controller()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
