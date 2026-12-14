// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

enum Providers {
  typealias Object = [String: Any]
  static let home = FileManager.default.homeDirectoryForCurrentUser
  static let path = [
    home.path + "/.local/bin", "/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin",
    "/usr/sbin",
  ]
  static func binary(_ name: String) -> URL? {
    path.map { URL(fileURLWithPath: $0).appendingPathComponent(name) }.first {
      FileManager.default.isExecutableFile(atPath: $0.path)
    }
  }
  static func object(_ data: Data) -> Object? {
    (try? JSONSerialization.jsonObject(with: data)) as? Object
  }
  static func invoke(_ exe: URL, _ args: [String], _ input: String = "", rpc: Bool = false) -> Data?
  {
    let p = Process()
    let out = Pipe()
    let stdin = Pipe()
    p.executableURL = exe
    p.arguments = args
    p.environment = ProcessInfo.processInfo.environment.merging([
      "PATH": path.joined(separator: ":")
    ]) { _, new in new }
    p.currentDirectoryURL = FileManager.default.temporaryDirectory
    p.standardInput = stdin
    p.standardOutput = out
    p.standardError = FileHandle.nullDevice
    do { try p.run() } catch { return nil }
    let writer = stdin.fileHandleForWriting
    let reader = out.fileHandleForReading
    defer {
      try? writer.close()
      try? reader.close()
      if p.isRunning { p.terminate() }
    }
    guard (try? writer.write(contentsOf: Data(input.utf8))) != nil else { return nil }
    if !rpc { try? writer.close() }
    let deadline = ProcessInfo.processInfo.systemUptime + 18
    var data = Data()
    while data.count < 2_000_000 && ProcessInfo.processInfo.systemUptime < deadline {
      var fd = pollfd(fd: reader.fileDescriptor, events: Int16(POLLIN), revents: 0)
      let ready = poll(&fd, 1, 500)
      if ready < 0 { return nil }
      if ready == 0 { continue }
      let bytes = reader.availableData
      if bytes.isEmpty { return rpc ? nil : data }
      data.append(bytes)
      if rpc {
        while let end = data.firstIndex(of: 10) {
          let line = Data(data[..<end])
          data.removeSubrange(...end)
          if object(line)?["id"] as? Int == 2 { return line }
        }
      }
    }
    return nil
  }
  static func parseCodex(_ d: Object) -> Usage? {
    var rows = [Limit]()
    for key in ["primary", "secondary"] {
      guard let w = d[key] as? Object, let n = w["windowDurationMins"] as? Int,
        let pct = w["usedPercent"] as? Double, (0...10000).contains(pct)
      else { continue }
      let label = [10080: "Settimana", 300: "Sessione · 5 ore", 1440: "Giorno"][n] ?? "\(n) min"
      rows.append(Limit(label: label, pct: pct, reset: w["resetsAt"] as? Double))
    }
    guard !rows.isEmpty else { return nil }
    let balance = (d["credits"] as? Object)?["balance"]
    let credits = (balance as? Double) ?? (balance as? String).flatMap { Double($0) }
    return Usage(
      plan: (d["planType"] as? String ?? "").capitalized, rows: rows,
      stamp: Date().timeIntervalSince1970, credits: credits)
  }
  static func codex() -> Usage? {
    let request = """
      {"id":1,"method":"initialize","params":{"clientInfo":{"name":"quotabar","version":"1.0.0"}}}
      {"method":"initialized"}
      {"id":2,"method":"account/rateLimits/read","params":{}}

      """
    guard let exe = binary("codex"), let response = invoke(exe, ["app-server"], request, rpc: true),
      let result = object(response)?["result"] as? Object,
      let limits = result["rateLimits"] as? Object
    else { return nil }
    return parseCodex(limits)
  }
  static func stamp(_ s: String?) -> Double? {
    guard let s else { return nil }
    let fmt = ISO8601DateFormatter()
    if let date = fmt.date(from: s) { return date.timeIntervalSince1970 }
    fmt.formatOptions.insert(.withFractionalSeconds)
    return fmt.date(from: s)?.timeIntervalSince1970
  }
  static func parseClaude(_ percent: Double, _ caches: [(Object, Double)], plan: String) -> Usage {
    let hits = caches.filter { abs(($0.0["weeklyUsage"] as? Double ?? -1) - percent) <= 0.06 }
    guard hits.count == 1 else {
      return Usage(
        plan: plan, rows: [Limit(label: "Settimana", pct: percent, reset: nil)],
        stamp: Date().timeIntervalSince1970, credits: nil)
    }
    let (d, time) = hits[0]
    var rows = [Limit]()
    for (key, name) in [
      ("session", "Sessione · 5 ore"), ("weekly", "Settimana"), ("fable", "Settimana · Fable"),
    ] {
      let reset = stamp(d[key + "ResetAt"] as? String)
      if let value = d[key + "Usage"] as? Double, (0...10000).contains(value),
        key != "fable" || reset != nil
      {
        rows.append(Limit(label: name, pct: value, reset: reset))
      }
    }
    return Usage(plan: plan, rows: rows, stamp: time, credits: nil)
  }
  static func files(_ path: String) -> [URL] {
    (try? FileManager.default.contentsOfDirectory(
      at: home.appendingPathComponent(path), includingPropertiesForKeys: nil)) ?? []
  }
  static func statusCommand() -> (URL, [String])? {
    if let exe = binary("ccstatusline") { return (exe, []) }
    guard let node = binary("node") else { return nil }
    for dir in files(".npm/_npx") {
      let pkg = dir.appendingPathComponent("node_modules/ccstatusline")
      guard let data = try? Data(contentsOf: pkg.appendingPathComponent("package.json")),
        let info = object(data), info["name"] as? String == "ccstatusline",
        info["version"] as? String == "2.2.34"
      else { continue }
      return (node, [pkg.appendingPathComponent("dist/ccstatusline.js").path])
    }
    return nil
  }
  static func claude() -> Usage? {
    guard let (exe, args) = statusCommand(),
      let cfg = Bundle.main.path(forResource: "usage", ofType: "json")
    else { return nil }
    let input =
      #"{"session_id":"quota-bar","model":{"id":"claude","display_name":"Claude"},"cwd":"/tmp","workspace":{"current_dir":"/tmp"},"transcript_path":"/dev/null"}"#
    guard let data = invoke(exe, args + ["--config", cfg], input + "\n"),
      let text = String(data: data, encoding: .utf8),
      let range = text.range(of: #"Weekly:\s*[0-9.]+%"#, options: .regularExpression),
      let value = Double(text[range].filter { $0.isNumber || $0 == "." }),
      (0...10000).contains(value)
    else { return nil }
    var caches = [(Object, Double)]()
    for file in files(".cache/ccstatusline")
    where file.lastPathComponent.hasPrefix("usage-") && file.pathExtension == "json" {
      guard let info = try? file.resourceValues(forKeys: [.contentModificationDateKey]),
        let date = info.contentModificationDate,
        let data = try? Data(contentsOf: file), let d = object(data)
      else { continue }
      caches.append((d, date.timeIntervalSince1970))
    }
    var plan = ""
    if let cli = binary("claude"), let data = invoke(cli, ["auth", "status", "--json"]) {
      plan = (object(data)?["subscriptionType"] as? String ?? "").capitalized
    }
    return parseClaude(value, caches, plan: plan)
  }
}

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
