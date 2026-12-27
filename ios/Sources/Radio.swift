import Foundation

// Backspin's radio, the counterpart of Radio.java on Android and listen.sh on the Kindle. It talks to the games
// server through files: Listen/request in; Backspin/status, round, round.url and round.more out, and the recording
// in the clip file. A round takes a song a live station is naming now, finds its year, and records it.

private let agent = "pocket-pumpkin-Listen/1.0"
private let liveSeconds = 20.0, firstSeconds = 6.0, nextSeconds = 30.0, nextWait = 90.0
private let ahead = 2, watchMax = 8

private struct Station: Sendable { let kinds: String; let url: String; let name: String }
private struct Song: Equatable, Sendable { let artist: String; let title: String }
private struct Found: Sendable { let year: Int; let artist: String; let title: String; let seconds: Int }
private struct Round: Sendable { let found: Found; let station: String; let clip: URL }

private func matches(_ s: String, _ pattern: String) -> Bool { s.range(of: pattern, options: .regularExpression) != nil }
private func replace(_ s: String, _ pattern: String, _ with: String = "") -> String {
    s.replacingOccurrences(of: pattern, with: with, options: .regularExpression)
}
private func clean(_ s: String) -> String {
    replace(replace(s, "[\\x00-\\x1f|]+", " "), "  +", " ").trimmingCharacters(in: .whitespaces)
}
private func simple(_ s: String) -> String {
    replace(s.lowercased().replacingOccurrences(of: "&", with: "and"), "[\\x00-\\x2f\\x3a-\\x40\\x5b-\\x60\\x7b-\\x7f]")
}
private func bare(_ s: String) -> String {   // without "(Radio Edit)", "[live]", "feat. ...", "- 2011 Remaster"
    var x = replace(replace(s, "\\s*\\([^()]*\\)"), "\\s*\\[[^\\[\\]]*\\]")
    x = replace(replace(x, "(?i)\\s+fe?a?t\\.? .*$"), "(?i)\\s+-\\s+[^-]*remaster.*$")
    return x.trimmingCharacters(in: .whitespaces)
}

private func request(_ url: URL, icy: Bool = false) -> URLRequest {
    var r = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8)
    r.setValue(agent, forHTTPHeaderField: "User-Agent")
    if icy { r.setValue("1", forHTTPHeaderField: "Icy-MetaData") }
    return r
}

private func json(_ address: String) async -> Any? {
    guard let url = URL(string: address), let (data, answer) = try? await URLSession.shared.data(for: request(url)),
          (answer as? HTTPURLResponse)?.statusCode == 200 else { return nil }
    return try? JSONSerialization.jsonObject(with: data)
}

private func encoded(_ s: String) -> String {
    s.addingPercentEncoding(withAllowedCharacters: CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))) ?? ""
}

/// "Artist - Title" from the stream's metadata, or nil.
private func nowPlaying(_ station: Station) async -> Song? {
    guard let url = URL(string: station.url) else { return nil }
    let end = Date().addingTimeInterval(8)
    do {
        let (bytes, answer) = try await URLSession.shared.bytes(for: request(url, icy: true))
        defer { bytes.task.cancel() }
        guard let head = answer as? HTTPURLResponse, head.statusCode == 200,
              let step = Int(head.value(forHTTPHeaderField: "icy-metaint") ?? ""), step > 0, step <= 65536 else { return nil }
        var audio = 0, block = 0, length = -1
        var meta: [UInt8] = []
        for try await byte in bytes {
            if audio < step {
                audio += 1
            } else if length < 0 {
                length = Int(byte) * 16
            } else {
                meta.append(byte)
            }
            if length >= 0, meta.count == length {
                let text = String(bytes: meta, encoding: .utf8) ?? String(bytes: meta, encoding: .isoLatin1) ?? ""
                if let at = text.range(of: "StreamTitle='"), let to = text.range(of: "';", range: at.upperBound..<text.endIndex) {
                    let title = String(text[at.upperBound..<to.lowerBound])
                    if !title.isEmpty { return song(title) }
                }
                block += 1
                if block == 4 { return nil }
                audio = 0; length = -1; meta = []
            }
            if audio % 4096 == 0, Date() > end { return nil }
        }
    } catch {
        return nil
    }
    return nil
}

private func song(_ s: String) -> Song? {
    guard let dash = s.range(of: "\\s+-\\s+", options: .regularExpression) else { return nil }
    let rawArtist = String(s[..<dash.lowerBound]), rawTitle = String(s[dash.upperBound...])
    let a = bare(rawArtist), t = bare(rawTitle), x = rawArtist.lowercased(), y = rawTitle.lowercased()
    if x.hasPrefix("unknown") || x.hasPrefix("various") || x == "artist" || matches(y, "^track\\s*\\d*$") || y.hasPrefix("unknown")
        || y.hasPrefix("untitled") || y.hasPrefix("no title") || y == "title" || x.contains("commercial") || y.contains("listener") {
        return nil   // placeholders and slogans
    }
    if simple(a).isEmpty || simple(t).isEmpty { return nil }
    return Song(artist: clean(a), title: clean(t))
}

private func lookAt(_ stations: [Station]) async -> [Song?] {
    await withTaskGroup(of: (Int, Song?).self) { group in
        for (i, s) in stations.enumerated() { group.addTask { (i, await nowPlaying(s)) } }
        var out = [Song?](repeating: nil, count: stations.count)
        for await (i, s) in group { out[i] = s }
        return out
    }
}

/// Records a stream for so many seconds; returns the bytes written. Cancelling the task ends the recording.
private func record(_ address: String, to file: URL, seconds: Double) async -> Int {
    guard let url = URL(string: address) else { return 0 }
    FileManager.default.createFile(atPath: file.path, contents: nil)
    guard let out = try? FileHandle(forWritingTo: file) else { return 0 }
    defer { try? out.close() }
    let end = Date().addingTimeInterval(seconds)
    var got = 0
    var buffer = Data()
    do {
        let (bytes, answer) = try await URLSession.shared.bytes(for: request(url))
        defer { bytes.task.cancel() }
        guard (answer as? HTTPURLResponse)?.statusCode == 200 else { return 0 }
        for try await byte in bytes {
            buffer.append(byte)
            if buffer.count >= 4096 {
                try out.write(contentsOf: buffer)
                got += buffer.count
                buffer.removeAll(keepingCapacity: true)
                if Date() > end || got > 4_000_000 || Task.isCancelled { break }
            }
        }
    } catch {
        return got
    }
    return got
}

private func year(_ date: Any?) -> Int {
    guard let d = date as? String, matches(d, "^\\d{4}") else { return 0 }
    return Int(d.prefix(4)) ?? 0
}

private func earlier(_ best: Found?, _ y: Int, _ artist: String, _ title: String, _ seconds: Int) -> Found {
    if let b = best, b.year <= y { return b }
    return Found(year: y, artist: clean(artist), title: clean(title), seconds: seconds)
}

private func itunes(_ artist: String, _ title: String) async -> Found? {
    let address = "https://itunes.apple.com/search?media=music&entity=song&limit=50&term=" + encoded(artist + " " + title)
    guard let results = (await json(address) as? [String: Any])?["results"] as? [[String: Any]] else { return nil }
    var best: Found?
    for r in results {
        let y = year(r["releaseDate"]), who = r["artistName"] as? String ?? "", what = bare(r["trackName"] as? String ?? "")
        if y > 0, simple(who).contains(simple(artist)), simple(what) == simple(title) {
            best = earlier(best, y, who, what, (r["trackTimeMillis"] as? Int ?? 0) / 1000)
        }
    }
    return best
}

private func quoted(_ s: String) -> String { replace(s, "[\"\\\\]") }

private func musicBrainz(_ artist: String, _ title: String) async -> Found? {
    let q = "artist:\"\(quoted(artist))\" AND recording:\"\(quoted(title))\""
    let address = "https://musicbrainz.org/ws/2/recording?fmt=json&limit=60&query=" + encoded(q)
    guard let recordings = (await json(address) as? [String: Any])?["recordings"] as? [[String: Any]] else { return nil }
    var best: Found?
    for r in recordings {
        let y = year(r["first-release-date"]), what = bare(r["title"] as? String ?? "")
        guard y > 0, simple(what) == simple(title), let credit = r["artist-credit"] as? [[String: Any]] else { continue }
        for c in credit {
            let who = c["name"] as? String ?? ""
            if simple(who).contains(simple(artist)) { best = earlier(best, y, who, what, (r["length"] as? Int ?? 0) / 1000) }
        }
    }
    return best
}

private func deezer(_ artist: String, _ title: String) async -> Found? {
    let q = "artist:\"\(quoted(artist))\" track:\"\(quoted(title))\""
    let address = "https://api.deezer.com/search?limit=15&q=" + encoded(q)
    guard let data = (await json(address) as? [String: Any])?["data"] as? [[String: Any]] else { return nil }
    var best: Found?
    var asked = 0
    for r in data {
        guard asked < 3, simple(bare(r["title"] as? String ?? "")) == simple(title), let id = r["id"] as? Int else { continue }
        asked += 1
        guard let t = await json("https://api.deezer.com/track/\(id)") as? [String: Any] else { continue }
        let y = year(t["release_date"]), who = (t["artist"] as? [String: Any])?["name"] as? String ?? ""
        if y > 1900, simple(who).contains(simple(artist)) {
            best = earlier(best, y, who, bare(t["title"] as? String ?? ""), t["duration"] as? Int ?? 0)
        }
    }
    return best
}

actor Radio {
    private let dir: URL, table: URL, clip: URL
    private let stations: [Station]
    private var queue: [Round] = []
    private var played: [String] = []
    private var years: [String: Found] = [:]
    private var kind = "any"
    private var maker: Task<Void, Never>?, filler: Task<Void, Never>?

    init(dir: URL, clip: URL, stationList: String) {
        self.dir = dir
        self.clip = clip
        table = dir.appendingPathComponent("Backspin")
        try? FileManager.default.createDirectory(at: table, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: dir.appendingPathComponent("Listen"), withIntermediateDirectories: true)
        stations = stationList.split(separator: "\n").compactMap {
            let f = $0.split(separator: "|", omittingEmptySubsequences: false)
            return f.count < 3 ? nil : Station(kinds: String(f[0]), url: String(f[1]), name: String(f[2]))
        }
    }

    func run() async {
        let asked = dir.appendingPathComponent("Listen/request")
        while !Task.isCancelled {
            if let line = try? String(contentsOf: asked, encoding: .utf8) {
                try? FileManager.default.removeItem(at: asked)
                handle(line.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init))
            }
            try? await Task.sleep(nanoseconds: 300_000_000)
        }
    }

    private func handle(_ words: [String]) {
        switch words.first {
        case "mystery" where words.count > 1:
            startRound(words[1])
        case "mystery_kind" where words.count > 1 && words[1] != kind:
            newKind(words[1])
            fill()
        case "mystery_end":
            maker?.cancel()
            filler?.cancel()
            filler = nil
            drop()
        default:
            break
        }
    }

    private func drop() {
        for r in queue { try? FileManager.default.removeItem(at: r.clip) }
        queue = []
    }

    private func newKind(_ k: String) {
        filler?.cancel()
        filler = nil
        kind = k
        NSLog("radio: kind %@", k)
        drop()
    }

    private func startRound(_ k: String) {
        maker?.cancel()
        if k != kind { newKind(k) }
        try? FileManager.default.removeItem(at: table.appendingPathComponent("round"))
        try? FileManager.default.removeItem(at: table.appendingPathComponent("round.more"))
        maker = Task {
            var ready: Round?
            while !queue.isEmpty, ready == nil {
                let r = queue.removeFirst()
                if FileManager.default.fileExists(atPath: r.clip.path) { ready = r }
            }
            do {
                if let r = ready {
                    try? FileManager.default.removeItem(at: clip)
                    try FileManager.default.moveItem(at: r.clip, to: clip)
                    publish(r, "0")
                    status("ok")
                } else {
                    try? FileManager.default.removeItem(at: clip)
                    try await find(k, next: false)
                }
                if FileManager.default.fileExists(atPath: table.appendingPathComponent("round").path) { fill() }
            } catch is CancellationError {
                NSLog("radio: round given up")
            } catch {
                status("error: the radio failed, try again")
            }
        }
    }

    private func fill() {
        if filler != nil { return }
        let k = kind
        filler = Task {
            var misses = 0
            while !Task.isCancelled, queue.count < ahead, misses < 3 {
                let before = queue.count
                do { try await find(k, next: true) } catch { return }
                misses = queue.count > before ? 0 : misses + 1
            }
            if !Task.isCancelled { filler = nil }
        }
    }

    // MARK: finding a song

    private func find(_ k: String, next: Bool) async throws {
        if !next { status("busy finding stations") }
        let all = await pick(k)
        try Task.checkCancellation()
        if all.isEmpty { if !next { status("error: no answer from the radio directory") }; return }
        var watch: [Station] = [], songs: [Song] = []
        var from = 0
        let top = min(all.count, 24)
        while watch.count < watchMax, from < top {
            let batch = Array(all[from..<min(from + 8, all.count)])
            from += 8
            for (station, found) in zip(batch, await lookAt(batch)) {
                if let s = found, watch.count < watchMax { watch.append(station); songs.append(s) }
            }
            try Task.checkCancellation()
            if !next, !watch.isEmpty { break }   // somebody is waiting: the first stations will do
        }
        if watch.isEmpty { if !next { status("error: no song found, try again") }; return }
        if next {   // nobody is waiting, and only a song from its start is worth keeping
            let end = Date().addingTimeInterval(nextWait)
            while Date() < end {
                try await Task.sleep(nanoseconds: 4_000_000_000)
                for (i, found) in (await lookAt(watch)).enumerated() {
                    guard let s = found, s != songs[i] else { continue }
                    songs[i] = s
                    if try await take(k, watch[i], s, next: true) { return }
                }
            }
            return
        }
        for (station, s) in zip(watch, songs) where try await take(k, station, s, next: false) { return }
        if from < top {   // none of the first ones had a year: the other stations
            let batch = Array(all[from..<top])
            for (station, found) in zip(batch, await lookAt(batch)) {
                if let s = found, try await take(k, station, s, next: false) { return }
            }
        }
        status("error: no song found, try again")
    }

    /// Stations without advertising first, in a new order each time; the radio directory only when there are too few.
    private func pick(_ k: String) async -> [Station] {
        let tag = k == "any" ? "" : k
        let decade = matches(tag, "^\\d0s$")
        var first: [Station] = [], rest: [Station] = []
        for s in stations {
            let kinds = " " + s.kinds + " "
            if decade, matches(s.kinds, "\\d0s"), !kinds.contains(" \(tag) ") { continue }   // another decade's reissues
            let fits = decade || tag.isEmpty
                ? !matches(s.kinds, "de|fr|es") && !(s.kinds == "hiphop" && s.url.contains("laut.fm"))
                : kinds.contains(" \(tag) ")
            if !fits { continue }
            if decade, kinds.contains(" \(tag) ") { first.append(s) } else { rest.append(s) }
        }
        var list = first.shuffled() + rest.shuffled()
        var directory: String?
        if decade {
            list = Array(list.prefix(8))
            directory = tag == "00s" || tag == "10s" ? "20" + tag : tag
        } else if tag == "hiphop" {
            directory = tag
        } else if !matches(tag, "^(de|en|fr|es|schlager)$"), list.count < 8 {
            directory = tag.isEmpty ? "pop" : tag
        }
        if let d = directory { list += await fromDirectory(d) }
        return list
    }

    private func fromDirectory(_ tag: String) async -> [Station] {
        for host in ["de1", "fi1", "de2"] {
            let address = "https://\(host).api.radio-browser.info/json/stations/search?hidebroken=true&codec=MP3&order=random&limit=40&tag=" + encoded(tag)
            guard let found = await json(address) as? [[String: Any]] else { continue }
            var out: [Station] = []
            for s in found where out.count < 16 {
                let url = s["url_resolved"] as? String ?? "", name = s["name"] as? String ?? ""
                if !url.hasPrefix("http") || url.contains(".m3u8") || s["hls"] as? Int == 1 { continue }
                if matches(name.lowercased(), "remix|dj|party|mix|top 100") { continue }   // the mixes' songs have no year
                out.append(Station(kinds: tag, url: url, name: clean(name)))
            }
            return out
        }
        return []
    }

    /// True when that song has a year, is new to this table, and is now recorded.
    private func take(_ k: String, _ station: Station, _ s: Song, next: Bool) async throws -> Bool {
        if s.artist.lowercased() == station.name.lowercased() { return false }   // the station names itself
        let key = (s.artist + "|" + s.title).lowercased()
        if played.contains(key) { return false }
        let looked = await yearOf(s.artist, s.title)
        try Task.checkCancellation()
        guard let f = looked else { return false }
        if matches(k, "^\\d0s$"), var from = Int(k.prefix(2)) {
            from += from < 30 ? 2000 : 1900
            if f.year < from || f.year >= from + 10 { return false }
        }
        if next {
            let file = dir.appendingPathComponent("next-\(UUID().uuidString).mp3")
            let got = await record(station.url, to: file, seconds: nextSeconds)
            var keep = got >= 100_000 && !Task.isCancelled
            if keep, let after = await nowPlaying(station), after != s { keep = false }   // two songs in the recording
            if !keep || Task.isCancelled {
                try? FileManager.default.removeItem(at: file)
                try Task.checkCancellation()
                return false
            }
            queue.append(Round(found: f, station: station.name, clip: file))
            remember(key)
            return true
        }
        status("busy recording it")
        try? FileManager.default.removeItem(at: clip)
        let round = Round(found: f, station: station.name, clip: clip)
        let target = clip
        let recorder = Task.detached { await record(station.url, to: target, seconds: liveSeconds) }
        return try await withTaskCancellationHandler {
            try await Task.sleep(nanoseconds: UInt64(firstSeconds * 1_000_000_000))
            if size() > 20_000 {   // start now, record on
                let more = table.appendingPathComponent("round.more")
                FileManager.default.createFile(atPath: more.path, contents: nil)
                publish(round, "")
                remember(key)
                status("ok")
                _ = await recorder.value
                try? FileManager.default.removeItem(at: more)
                return true
            }
            _ = await recorder.value
            try Task.checkCancellation()
            if size() <= 100_000 { return false }
            publish(round, "")
            remember(key)
            status("ok")
            return true
        } onCancel: {
            recorder.cancel()
        }
    }

    private func size() -> Int {
        (try? FileManager.default.attributesOfItem(atPath: clip.path)[.size] as? Int) ?? 0
    }

    private func remember(_ key: String) {
        played.append(key)
        if played.count > 200 { played.removeFirst() }
    }

    private func yearOf(_ artist: String, _ title: String) async -> Found? {
        let key = (artist + "|" + title).lowercased()
        if let f = years[key] { return f }
        let first = replace(replace(replace(artist, " *[,&;/].*"), " [xX] .*"), "(?i) (vs\\.* |feat|ft\\.*).*")
        var f = await itunes(artist, title)
        if f == nil { f = await itunes(title, artist) }   // some stations name it the other way round
        if f == nil, !first.isEmpty, first != artist { f = await itunes(first, title) }
        if f == nil { f = await musicBrainz(first.isEmpty ? artist : first, title) }
        if f == nil { f = await deezer(first.isEmpty ? artist : first, title) }
        if let f { years[key] = f }
        return f
    }

    // MARK: the files the server reads

    private func publish(_ r: Round, _ age: String) {
        put("round.url", "clip")
        put("round", "\(r.found.year)|\(r.found.artist)|\(r.found.title)|\(r.station)|\(r.found.seconds)|\(age)")
        NSLog("radio: round from %@ (%d), kind %@", r.station, r.found.year, kind)
    }

    private func status(_ s: String) { put("status", s) }

    private func put(_ name: String, _ text: String) {   // whole or not at all; Windows-1252 like the Kindle
        let data = (text + "\n").data(using: .windowsCP1252, allowLossyConversion: true) ?? Data()
        try? data.write(to: table.appendingPathComponent(name), options: .atomic)
    }
}
