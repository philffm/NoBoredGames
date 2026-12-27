package org.pocketpumpkin.games;

import android.util.Log;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLEncoder;
import java.nio.ByteBuffer;
import java.nio.charset.CharacterCodingException;
import java.nio.charset.Charset;
import java.nio.charset.CodingErrorAction;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.StandardCopyOption;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.json.JSONArray;
import org.json.JSONObject;

/**
 * Backspin's radio, the counterpart of the Kindle's listen.sh and listen.lua. It talks to the games server through
 * the same files: Listen/request in; Backspin/status, round, round.url and round.more out, and the recording in the
 * clip file. A round takes a song a live station is naming right now, finds its year, and records it for the phones.
 */
final class Radio {
    private static final String UA = "pocket-pumpkin-Listen/1.0", TAG = "radio";
    private static final int LIVE_SECONDS = 20, FIRST_SECONDS = 6, NEXT_SECONDS = 30, NEXT_WAIT = 90, AHEAD = 2, WATCH = 8;

    private static final class Station { String kinds, url, name; }
    private static final class Song { String artist, title; }
    private static final class Found { int year, seconds; String artist, title; }
    private static final class Round { Found found; String station; File clip; }
    private static final class Cancelled extends Exception { }

    private final File dir, clip, table;
    private final List<Station> stations = new ArrayList<>();
    private final ExecutorService look = Executors.newFixedThreadPool(8);
    private final ArrayDeque<Round> queue = new ArrayDeque<>();
    private final LinkedHashSet<String> played = new LinkedHashSet<>();
    private final Map<String, Found> years = new HashMap<>();
    private volatile boolean running = true;
    private volatile String wanted = null;   // the kind of the round somebody is waiting for
    private volatile int roundNo, queueNo;   // a new number cancels what was being done
    private String kind = "any";
    private Thread poller, maker, filler;

    Radio(File dir, File clip, String stationList) {
        this.dir = dir;
        this.clip = clip;
        this.table = new File(dir, "Backspin");
        new File(dir, "Listen").mkdirs();
        table.mkdirs();
        for (String line : stationList.split("\n")) {
            String[] f = line.split("\\|", -1);
            if (f.length < 3) continue;
            Station s = new Station();
            s.kinds = f[0]; s.url = f[1]; s.name = f[2];
            stations.add(s);
        }
    }

    void start() {
        poller = new Thread(() -> {
            File request = new File(dir, "Listen/request");
            while (running) {
                try {
                    if (request.exists()) {
                        String line = new String(Files.readAllBytes(request.toPath()), StandardCharsets.US_ASCII).trim();
                        request.delete();
                        handle(line.split(" "));
                    }
                    Thread.sleep(300);
                } catch (InterruptedException e) {
                    return;
                } catch (IOException e) {
                    Log.w(TAG, e);
                }
            }
        });
        poller.start();
    }

    void stop() {
        running = false;
        roundNo++;
        queueNo++;
        if (poller != null) poller.interrupt();
        look.shutdownNow();
        clip.delete();
        for (Round r : drain()) r.clip.delete();
    }

    private void handle(String[] a) {
        if (a[0].equals("mystery") && a.length > 1) round(a[1]);
        else if (a[0].equals("mystery_kind") && a.length > 1) {
            if (!a[1].equals(kind)) { newKind(a[1]); fill(); }
        } else if (a[0].equals("mystery_end")) {
            roundNo++;
            queueNo++;
            for (Round r : drain()) r.clip.delete();
        }
    }

    private synchronized List<Round> drain() {
        List<Round> all = new ArrayList<>(queue);
        queue.clear();
        return all;
    }

    private void newKind(String k) {
        queueNo++;
        kind = k;
        filler = null;   // the old one gives up at its next step; a new one may start at once
        Log.i(TAG, "kind " + k);
        for (Round r : drain()) r.clip.delete();
    }

    private void round(String k) {
        final int me = ++roundNo;
        if (!k.equals(kind)) newKind(k);
        new File(table, "round").delete();
        new File(table, "round.more").delete();
        maker = new Thread(() -> {
            try {
                Round ready;
                synchronized (this) { ready = queue.pollFirst(); }
                while (ready != null && !ready.clip.exists()) synchronized (this) { ready = queue.pollFirst(); }
                if (ready != null) {
                    Files.move(ready.clip.toPath(), clip.toPath(), StandardCopyOption.REPLACE_EXISTING);
                    publish(ready, "0");
                    status("ok");
                } else {
                    clip.delete();
                    find(k, false, me);
                }
                if (new File(table, "round").exists()) fill();
            } catch (Cancelled e) {
                Log.i(TAG, "round given up");
            } catch (Exception e) {
                Log.w(TAG, e);
                if (me == roundNo) status("error: the radio failed, try again");
            }
        });
        maker.start();
    }

    private synchronized void fill() {
        if (filler != null && filler.isAlive()) return;
        final int me = queueNo;
        final String k = kind;
        filler = new Thread(() -> {
            try {
                for (int misses = 0; running && me == queueNo && queueSize() < AHEAD && misses < 3; ) {
                    int before = queueSize();
                    find(k, true, me);
                    misses = queueSize() > before ? 0 : misses + 1;
                }
            } catch (Cancelled e) {
                Log.i(TAG, "preparing given up");
            } catch (Exception e) {
                Log.w(TAG, e);
            }
        });
        filler.start();
    }

    private synchronized int queueSize() { return queue.size(); }

    private void check(boolean next, int me) throws Cancelled {
        if (!running || me != (next ? queueNo : roundNo)) throw new Cancelled();
    }

    // ---------------------------------------------------------------- finding a song

    private void find(String k, boolean next, int me) throws Exception {
        if (!next) status("busy finding stations");
        List<Station> all = pick(k);
        if (all.isEmpty()) { if (!next) status("error: no answer from the radio directory"); return; }
        List<Station> watch = new ArrayList<>();
        List<Song> songs = new ArrayList<>();
        int from = 0;
        while (watch.size() < WATCH && from < Math.min(all.size(), 24)) {
            List<Station> batch = all.subList(from, Math.min(from + 8, all.size()));
            from += 8;
            List<Song> now = lookAt(batch);
            for (int i = 0; i < batch.size(); i++)
                if (now.get(i) != null && watch.size() < WATCH) { watch.add(batch.get(i)); songs.add(now.get(i)); }
            check(next, me);
            if (!next && !watch.isEmpty()) break;   // somebody is waiting: the first stations will do
        }
        if (watch.isEmpty()) { if (!next) status("error: no song found, try again"); return; }
        if (next) {   // nobody is waiting, and only a song from its start is worth keeping
            long began = System.currentTimeMillis();
            while (System.currentTimeMillis() - began < NEXT_WAIT * 1000L) {
                Thread.sleep(4000);
                check(true, me);
                List<Song> now = lookAt(watch);
                for (int i = 0; i < watch.size(); i++) {
                    Song s = now.get(i);
                    if (s == null || same(s, songs.get(i))) continue;
                    songs.set(i, s);
                    if (take(k, watch.get(i), s, true, me)) return;
                }
            }
            return;
        }
        for (int i = 0; i < watch.size(); i++) if (take(k, watch.get(i), songs.get(i), false, me)) return;
        if (from < Math.min(all.size(), 24)) {   // none of the first ones had a year: the other stations
            List<Station> batch = all.subList(from, Math.min(all.size(), 24));
            List<Song> now = lookAt(batch);
            for (int i = 0; i < batch.size(); i++)
                if (now.get(i) != null && take(k, batch.get(i), now.get(i), false, me)) return;
        }
        status("error: no song found, try again");
    }

    /** Stations without advertising first, in a new order each time; the radio directory only when there are too few. */
    private List<Station> pick(String k) {
        String tag = k.equals("any") ? "" : k;
        boolean decade = tag.matches("\\d0s");
        List<Station> first = new ArrayList<>(), rest = new ArrayList<>();
        for (Station s : stations) {
            String kinds = " " + s.kinds + " ";
            if (decade && s.kinds.matches(".*\\d0s.*") && !kinds.contains(" " + tag + " ")) continue;   // another decade's reissues
            boolean fits = decade || tag.isEmpty()
                    ? !s.kinds.matches(".*(de|fr|es).*") && !(s.kinds.equals("hiphop") && s.url.contains("laut.fm"))
                    : kinds.contains(" " + tag + " ");
            if (fits) (decade && kinds.contains(" " + tag + " ") ? first : rest).add(s);
        }
        Collections.shuffle(first);
        Collections.shuffle(rest);
        first.addAll(rest);
        String directory = null;
        if (decade) {
            if (first.size() > 8) first = new ArrayList<>(first.subList(0, 8));
            directory = tag.equals("00s") || tag.equals("10s") ? "20" + tag : tag;
        } else if (tag.equals("hiphop")) directory = tag;
        else if (!tag.matches("de|en|fr|es|schlager") && first.size() < 8) directory = tag.isEmpty() ? "pop" : tag;
        if (directory != null) first.addAll(fromDirectory(directory));
        return first;
    }

    private List<Station> fromDirectory(String tag) {
        List<Station> out = new ArrayList<>();
        for (String host : new String[] { "de1", "fi1", "de2" }) {
            try {
                JSONArray a = new JSONArray(get("https://" + host + ".api.radio-browser.info/json/stations/search?hidebroken=true&codec=MP3&order=random&limit=40&tag=" + enc(tag)));
                for (int i = 0; i < a.length() && out.size() < 16; i++) {
                    JSONObject o = a.getJSONObject(i);
                    String url = o.optString("url_resolved"), name = o.optString("name").trim();
                    if (!url.startsWith("http") || url.contains(".m3u8") || o.optInt("hls") == 1) continue;
                    if (name.toLowerCase().matches(".*(remix|dj|party|mix|top 100).*")) continue;   // the mixes' songs have no year
                    Station s = new Station();
                    s.kinds = tag; s.url = url; s.name = clean(name);
                    out.add(s);
                }
                return out;
            } catch (Exception e) {
                Log.i(TAG, "directory " + host + ": " + e);
            }
        }
        return out;
    }

    private List<Song> lookAt(List<Station> batch) throws InterruptedException {
        List<Future<Song>> f = new ArrayList<>();
        for (Station s : batch) f.add(look.submit(() -> nowPlaying(s)));
        List<Song> out = new ArrayList<>();
        for (Future<Song> x : f) {
            try { out.add(x.get()); }
            catch (InterruptedException e) { throw e; }
            catch (Exception e) { out.add(null); }
        }
        return out;
    }

    private static boolean same(Song a, Song b) { return a.artist.equals(b.artist) && a.title.equals(b.title); }

    /** True when that song has a year, is new to this table, and is now recorded. */
    private boolean take(String k, Station st, Song s, boolean next, int me) throws Exception {
        if (s.artist.equalsIgnoreCase(st.name)) return false;   // the station names itself
        String key = (s.artist + "|" + s.title).toLowerCase();
        synchronized (played) { if (played.contains(key)) return false; }
        Found f = yearOf(s.artist, s.title);
        check(next, me);
        if (f == null) return false;
        if (k.matches("\\d0s")) {
            int from = Integer.parseInt(k.substring(0, 2));
            from += from < 30 ? 2000 : 1900;
            if (f.year < from || f.year >= from + 10) return false;
        }
        Round r = new Round();
        r.found = f;
        r.station = st.name;
        if (next) {
            r.clip = new File(dir, "next-" + System.nanoTime() + ".mp3");
            if (record(st.url, r.clip, NEXT_SECONDS, () -> me != queueNo) < 100000) { r.clip.delete(); return false; }
            Song after = nowPlaying(st);
            if (after != null && !same(after, s)) { r.clip.delete(); return false; }   // two songs in the recording
            synchronized (this) {
                if (me != queueNo) { r.clip.delete(); throw new Cancelled(); }
                queue.add(r);
            }
            remember(key);
            return true;
        }
        status("busy recording it");
        clip.delete();
        Thread recorder = new Thread(() -> record(st.url, clip, LIVE_SECONDS, () -> me != roundNo));
        recorder.start();
        recorder.join(FIRST_SECONDS * 1000L);
        check(false, me);
        if (recorder.isAlive() && clip.length() > 20000) {   // start now, record on
            new File(table, "round.more").createNewFile();
            publish(r, "");
            remember(key);
            status("ok");
            recorder.join();
            new File(table, "round.more").delete();
            return true;
        }
        recorder.join();
        check(false, me);
        if (clip.length() <= 100000) return false;
        publish(r, "");
        remember(key);
        status("ok");
        return true;
    }

    private void remember(String key) {
        synchronized (played) {
            played.add(key);
            if (played.size() > 200) played.remove(played.iterator().next());
        }
    }

    // ---------------------------------------------------------------- the files the server reads

    private void publish(Round r, String age) throws IOException {
        put("round.url", "clip");
        Log.i(TAG, "round from " + r.station + " (" + r.found.year + "), kind " + kind);
        put("round", r.found.year + "|" + r.found.artist + "|" + r.found.title + "|" + r.station + "|" + r.found.seconds + "|" + age);
    }

    private void status(String s) {
        try { put("status", s); } catch (IOException e) { Log.w(TAG, e); }
    }

    private synchronized void put(String name, String text) throws IOException {   // whole or not at all; Windows-1252 like the Kindle
        File tmp = new File(table, name + ".tmp");
        try (OutputStream out = new FileOutputStream(tmp)) {
            out.write((text + "\n").getBytes(Charset.forName("windows-1252")));
        }
        Files.move(tmp.toPath(), new File(table, name).toPath(), StandardCopyOption.REPLACE_EXISTING);
    }

    // ---------------------------------------------------------------- the net

    private static HttpURLConnection open(String url, boolean icy) throws IOException {   // follows redirects, also from http to https
        for (int hop = 0; hop < 5; hop++) {
            HttpURLConnection c = (HttpURLConnection) new URL(url).openConnection();
            c.setInstanceFollowRedirects(false);
            c.setConnectTimeout(6000);
            c.setReadTimeout(8000);
            c.setRequestProperty("User-Agent", UA);
            if (icy) c.setRequestProperty("Icy-MetaData", "1");
            int code = c.getResponseCode();
            if (code >= 300 && code < 400) {
                String to = c.getHeaderField("Location");
                c.disconnect();
                if (to == null) break;
                url = new URL(new URL(url), to).toString();
                continue;
            }
            if (code != 200) { c.disconnect(); throw new IOException("HTTP " + code); }
            return c;
        }
        throw new IOException("too many redirects");
    }

    private static String get(String url) throws IOException {
        HttpURLConnection c = open(url, false);
        try (InputStream in = c.getInputStream()) {
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] b = new byte[8192];
            for (int n; (n = in.read(b)) > 0 && out.size() < 4_000_000; ) out.write(b, 0, n);
            return out.toString("UTF-8");
        } finally {
            c.disconnect();
        }
    }

    private interface Stop { boolean now(); }

    /** Records a stream for so many seconds; returns the bytes written. */
    private static long record(String url, File to, int seconds, Stop stop) {
        long got = 0, end = System.currentTimeMillis() + seconds * 1000L;
        try {
            HttpURLConnection c = open(url, false);
            try (InputStream in = c.getInputStream(); OutputStream out = new FileOutputStream(to)) {
                byte[] b = new byte[4096];
                for (int n; System.currentTimeMillis() < end && !stop.now() && got < 4_000_000 && (n = in.read(b)) > 0; got += n) {
                    out.write(b, 0, n);
                    out.flush();
                }
            } finally {
                c.disconnect();
            }
        } catch (IOException e) {
            Log.i(TAG, "record: " + e);
        }
        return got;
    }

    private static final Pattern TITLE = Pattern.compile("StreamTitle='(.*?)';"), SPLIT = Pattern.compile("^(.*?)\\s+-\\s+(.+)$");

    /** "Artist - Title" from the stream's metadata, or null. */
    private static Song nowPlaying(Station st) {
        long end = System.currentTimeMillis() + 8000;
        try {
            HttpURLConnection c = open(st.url, true);
            try (InputStream in = c.getInputStream()) {
                int step = c.getHeaderFieldInt("icy-metaint", 0);
                if (step <= 0 || step > 65536) return null;
                for (int block = 0; block < 4 && System.currentTimeMillis() < end; block++) {
                    if (read(in, step) == null) return null;
                    int len = in.read();
                    if (len < 0) return null;
                    byte[] meta = read(in, len * 16);
                    if (meta == null) return null;
                    Matcher m = TITLE.matcher(decode(meta));
                    if (m.find() && !m.group(1).isEmpty()) return song(m.group(1));
                }
            } finally {
                c.disconnect();
            }
        } catch (Exception e) {
            return null;
        }
        return null;
    }

    private static byte[] read(InputStream in, int n) throws IOException {
        byte[] b = new byte[n];
        for (int at = 0, r; at < n; at += r) if ((r = in.read(b, at, n - at)) < 0) return null;
        return b;
    }

    private static String decode(byte[] b) {   // UTF-8 if it is, else Latin-1
        try {
            return StandardCharsets.UTF_8.newDecoder().onMalformedInput(CodingErrorAction.REPORT).decode(ByteBuffer.wrap(b)).toString();
        } catch (CharacterCodingException e) {
            return new String(b, StandardCharsets.ISO_8859_1);
        }
    }

    private static Song song(String s) {
        Matcher m = SPLIT.matcher(s);
        if (!m.find()) return null;
        String a = bare(m.group(1)), t = bare(m.group(2)), x = m.group(1).toLowerCase(), y = m.group(2).toLowerCase();
        if (x.startsWith("unknown") || x.startsWith("various") || x.equals("artist") || y.matches("track\\s*\\d*") || y.startsWith("unknown")
                || y.startsWith("untitled") || y.startsWith("no title") || y.equals("title") || x.contains("commercial") || y.contains("listener"))
            return null;   // placeholders and slogans
        if (simple(a).isEmpty() || simple(t).isEmpty()) return null;
        Song r = new Song();
        r.artist = clean(a); r.title = clean(t);
        return r;
    }

    private static String clean(String s) { return s.replaceAll("[\\x00-\\x1f|]+", " ").replaceAll("  +", " ").trim(); }
    private static String simple(String s) { return s.toLowerCase().replace("&", "and").replaceAll("[\\x00-\\x2f\\x3a-\\x40\\x5b-\\x60\\x7b-\\x7f]", ""); }
    private static String bare(String s) {   // without "(Radio Edit)", "[live]", "feat. ...", "- 2011 Remaster"
        return s.replaceAll("\\s*\\([^()]*\\)", "").replaceAll("\\s*\\[[^\\[\\]]*\\]", "")
                .replaceAll("(?i)\\s+fe?a?t\\.? .*$", "").replaceAll("(?i)\\s+-\\s+[^-]*remaster.*$", "").trim();
    }
    private static String enc(String s) throws IOException { return URLEncoder.encode(s, "UTF-8"); }

    // ---------------------------------------------------------------- the year of a song

    private Found yearOf(String artist, String title) {
        String key = (artist + "|" + title).toLowerCase();
        synchronized (years) { if (years.containsKey(key)) return years.get(key); }
        String first = artist.replaceAll(" *[,&;/].*", "").replaceAll(" [xX] .*", "").replaceAll("(?i) (vs\\.* |feat|ft\\.*).*", "");
        Found f = itunes(artist, title);
        if (f == null) f = itunes(title, artist);   // some stations name it the other way round
        if (f == null && !first.isEmpty() && !first.equals(artist)) f = itunes(first, title);
        if (f == null) f = musicBrainz(first.isEmpty() ? artist : first, title);
        if (f == null) f = deezer(first.isEmpty() ? artist : first, title);
        if (f != null) synchronized (years) { years.put(key, f); }
        return f;
    }

    private static Found found(Found best, int year, String artist, String title, int seconds) {
        if (best != null && best.year <= year) return best;
        Found f = new Found();
        f.year = year; f.artist = clean(artist); f.title = clean(title); f.seconds = seconds;
        return f;
    }

    private static int year(String date) { return date.matches("\\d{4}.*") ? Integer.parseInt(date.substring(0, 4)) : 0; }

    private static Found itunes(String artist, String title) {
        Found best = null;
        try {
            JSONArray a = new JSONObject(get("https://itunes.apple.com/search?media=music&entity=song&limit=50&term=" + enc(artist + " " + title))).getJSONArray("results");
            for (int i = 0; i < a.length(); i++) {
                JSONObject o = a.getJSONObject(i);
                int y = year(o.optString("releaseDate"));
                if (y > 0 && simple(o.optString("artistName")).contains(simple(artist)) && simple(bare(o.optString("trackName"))).equals(simple(title)))
                    best = found(best, y, o.optString("artistName"), bare(o.optString("trackName")), o.optInt("trackTimeMillis") / 1000);
            }
        } catch (Exception e) {
            Log.i(TAG, "iTunes: " + e);
        }
        return best;
    }

    private static Found musicBrainz(String artist, String title) {
        Found best = null;
        try {
            String q = "artist:\"" + artist.replaceAll("[\"\\\\]", "") + "\" AND recording:\"" + title.replaceAll("[\"\\\\]", "") + "\"";
            JSONArray a = new JSONObject(get("https://musicbrainz.org/ws/2/recording?fmt=json&limit=60&query=" + enc(q))).getJSONArray("recordings");
            for (int i = 0; i < a.length(); i++) {
                JSONObject o = a.getJSONObject(i);
                int y = year(o.optString("first-release-date"));
                JSONArray credit = o.optJSONArray("artist-credit");
                if (y == 0 || credit == null || !simple(bare(o.optString("title"))).equals(simple(title))) continue;
                for (int j = 0; j < credit.length(); j++) {
                    String who = credit.getJSONObject(j).optString("name");
                    if (simple(who).contains(simple(artist))) best = found(best, y, who, bare(o.optString("title")), o.optInt("length") / 1000);
                }
            }
        } catch (Exception e) {
            Log.i(TAG, "MusicBrainz: " + e);
        }
        return best;
    }

    private static Found deezer(String artist, String title) {
        Found best = null;
        try {
            String q = "artist:\"" + artist.replaceAll("[\"\\\\]", "") + "\" track:\"" + title.replaceAll("[\"\\\\]", "") + "\"";
            JSONArray a = new JSONObject(get("https://api.deezer.com/search?limit=15&q=" + enc(q))).getJSONArray("data");
            for (int i = 0, n = 0; i < a.length() && n < 3; i++) {
                JSONObject o = a.getJSONObject(i);
                if (!simple(bare(o.optString("title"))).equals(simple(title))) continue;
                n++;
                JSONObject t = new JSONObject(get("https://api.deezer.com/track/" + o.getLong("id")));
                int y = year(t.optString("release_date"));
                String who = t.getJSONObject("artist").optString("name");
                if (y > 1900 && simple(who).contains(simple(artist))) best = found(best, y, who, bare(t.optString("title")), t.optInt("duration"));
            }
        } catch (Exception e) {
            Log.i(TAG, "Deezer: " + e);
        }
        return best;
    }
}
