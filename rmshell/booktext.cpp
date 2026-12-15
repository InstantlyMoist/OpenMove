#include "booktext.h"
#include <QDir>
#include <QHash>
#include <QMap>
#include <QRegularExpression>
#include <QStringList>
#include <QUrl>
#include <zlib.h>

// Chinese/Japanese/Korean letters and punctuation (not the ideographic space U+3000)
#define CJK_CLASS "[\\x{1100}-\\x{115F}\\x{2E80}-\\x{2FFF}\\x{3001}-\\x{33FF}\\x{3400}-\\x{4DBF}\\x{4E00}-\\x{9FFF}\\x{AC00}-\\x{D7A3}\\x{F900}-\\x{FAFF}\\x{FE30}-\\x{FE4F}\\x{FF01}-\\x{FF60}]"

// Paragraphs separated by a blank line, runs of white space collapsed (like BooksLib.clean). A line break
// between two CJK characters is dropped instead of becoming a space (CJK text has no spaces between words).
QString webReflow(const QString &text) {
    QString t = text; t.replace("\r\n", "\n"); t.replace('\r', '\n');
    if (t.startsWith(QChar(0xFEFF))) t.remove(0, 1);
    static const QRegularExpression para("\n\\s*\n");
    static const QRegularExpression indentBreak("[ \\t]*\n[ \\t]*(?=\\x{3000})");
    t.replace(QChar(0x2029), "\n\n");
    t.replace(indentBreak, "\n\n");
    static const QRegularExpression cjkWrap("(" CJK_CLASS ")[ \\t]*\n[ \\t]*(?=" CJK_CLASS ")");
    static const QRegularExpression marks("[\\x{E004}\\x{E007}][0-9]*\\x{E005}|[\\x{E000}-\\x{E007}]");
    QStringList out;
    QString pending;                                   // marks of a paragraph with no text: go to the next one
    for (QString p : t.split(para)) {
        p.replace(cjkWrap, "\\1");
        const QString q = p.simplified();
        if (q.isEmpty()) continue;
        if (QString(q).remove(marks).trimmed().isEmpty()) { pending += q; continue; }
        out << pending + q; pending.clear();
    }
    if (!pending.isEmpty() && !out.isEmpty()) out.last() += pending;
    return out.join("\n\n");
}

// A plain text file. Many files (most Chinese .txt books) have no blank lines between paragraphs: each line
// is a paragraph, or each paragraph starts with an indent (two spaces, a tab or the ideographic space "　").
// Files with blank lines between paragraphs keep the usual rule (wrapped lines are joined).
QString webTxtText(const QString &raw) {
    QString t = raw; t.replace("\r\n", "\n"); t.replace('\r', '\n');
    if (t.startsWith(QChar(0xFEFF))) t.remove(0, 1);
    const QStringList lines = t.split('\n');
    auto indented = [](const QString &l) { return l.startsWith(QChar(0x3000)) || l.startsWith('\t') || l.startsWith("  "); };
    int gaps = 0, full = 0, ind = 0;                    // gaps: runs of blank lines between two lines of text
    bool gap = false;
    for (const QString &l : lines) {
        if (l.trimmed().isEmpty()) { gap = full > 0; continue; }
        if (gap) { ++gaps; gap = false; }
        ++full; if (indented(l)) ++ind;
    }
    if (full == 0 || gaps * 25 >= full) return webReflow(t);               // blank lines between paragraphs
    const bool byIndent = ind * 33 > full && ind * 5 < full * 4;           // 3% to 80% of the lines start indented
    QString out; out.reserve(t.size() + full * 2);
    for (const QString &l : lines) {
        if (l.trimmed().isEmpty()) { out += "\n\n"; continue; }
        out += (!byIndent || indented(l)) ? "\n\n" : "\n";
        out += l;
    }
    return webReflow(out);
}

static bool inflateData(const uchar *src, qint64 n, qint64 expect, QByteArray *out, bool zlibHeader) {
    const qint64 cap = 120LL * 1024 * 1024;
    z_stream z{};
    if (inflateInit2(&z, zlibHeader ? 15 : -15) != Z_OK) return false;
    z.next_in = const_cast<Bytef *>(src); z.avail_in = uInt(n);
    out->clear();
    char buf[65536];
    int r = Z_OK;
    while (r == Z_OK) {
        z.next_out = reinterpret_cast<Bytef *>(buf); z.avail_out = sizeof buf;
        r = inflate(&z, Z_NO_FLUSH);
        out->append(buf, int(sizeof buf - z.avail_out));
        if (out->size() > cap || (expect > 0 && out->size() > expect + 1024)) { r = Z_DATA_ERROR; break; }
    }
    inflateEnd(&z);
    return r == Z_STREAM_END || (zlibHeader && !out->isEmpty());
}
static quint32 le32(const QByteArray &b, qint64 o) { return quint32(uchar(b[int(o)])) | quint32(uchar(b[int(o) + 1])) << 8 | quint32(uchar(b[int(o) + 2])) << 16 | quint32(uchar(b[int(o) + 3])) << 24; }
static quint16 le16(const QByteArray &b, qint64 o) { return quint16(uchar(b[int(o)]) | uchar(b[int(o) + 1]) << 8); }

struct ZipEntry { qint64 off, csize, usize; int method; };
static QMap<QString, ZipEntry> zipIndex(const QByteArray &z) {
    QMap<QString, ZipEntry> m;
    int e = -1;
    for (int i = int(z.size()) - 22; i >= 0 && i > int(z.size()) - 22 - 65536; --i)
        if (le32(z, i) == 0x06054b50) { e = i; break; }
    if (e < 0) return m;
    int n = le16(z, e + 10);
    qint64 p = le32(z, e + 16);
    for (int i = 0; i < n && p + 46 <= z.size() && le32(z, p) == 0x02014b50; ++i) {
        int nl = le16(z, p + 28), el = le16(z, p + 30), cl = le16(z, p + 32);
        if (p + 46 + nl > z.size()) break;
        ZipEntry ze{ qint64(le32(z, p + 42)), qint64(le32(z, p + 20)), qint64(le32(z, p + 24)), le16(z, p + 10) };
        m.insert(QString::fromUtf8(z.mid(int(p) + 46, nl)), ze);
        p += 46 + nl + el + cl;
    }
    return m;
}
static QByteArray zipRead(const QByteArray &z, const QMap<QString, ZipEntry> &idx, const QString &name) {
    auto it = idx.constFind(name);
    if (it == idx.constEnd() || it->usize > 100LL * 1024 * 1024) return {};
    qint64 o = it->off;
    if (o + 30 > z.size() || le32(z, o) != 0x04034b50) return {};
    qint64 d = o + 30 + le16(z, o + 26) + le16(z, o + 28);
    if (d < 0 || d + it->csize > z.size()) return {};
    if (it->method == 0) return z.mid(int(d), int(it->csize));
    QByteArray out;
    return it->method == 8 && inflateData(reinterpret_cast<const uchar *>(z.constData()) + d, it->csize, it->usize, &out, false) ? out : QByteArray();
}
static QString decodeEntities(QString t) {
    static const QRegularExpression num("&#(x?)([0-9A-Fa-f]+);");
    QString out; int last = 0;
    auto it = num.globalMatch(t);
    while (it.hasNext()) {
        auto m = it.next();
        out += t.mid(last, m.capturedStart() - last);
        bool ok = false; uint c = m.captured(2).toUInt(&ok, m.captured(1).isEmpty() ? 10 : 16);
        if (ok && c > 0 && c < 0x110000) out += QString::fromUcs4(reinterpret_cast<const char32_t *>(&c), 1);
        last = m.capturedEnd();
    }
    out += t.mid(last);
    out.replace("&nbsp;", " ").replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", "\"").replace("&apos;", "'")
       .replace("&mdash;", QString(QChar(0x2014))).replace("&ndash;", QString(QChar(0x2013))).replace("&hellip;", QString(QChar(0x2026)))
       .replace("&amp;", "&");
    return out;
}
// Tables: one paragraph per row: "\x1E" (or "\x1D" for a header row) and then the cells separated by "\x1F".
// The reader draws these rows as a table (BooksLib.isRow); a cell's paragraphs are joined.
static QString tablesToText(const QString &html) {
    const auto opt = QRegularExpression::CaseInsensitiveOption | QRegularExpression::DotMatchesEverythingOption;
    static const QRegularExpression table("<table\\b.*?</table>", opt), row("<tr\\b.*?</tr>", opt),
        cell("<t[dh]\\b[^>]*>(.*?)</t[dh]>", opt), block("<br\\b[^>]*>|</\\s*(p|div|li|h[1-6])\\s*>", opt), tag("<[^>]*>", opt);
    QString out; qsizetype last = 0;
    auto tm = table.globalMatch(html);
    while (tm.hasNext()) {
        const auto m = tm.next();
        out += html.mid(last, m.capturedStart() - last);
        last = m.capturedEnd();
        QStringList rows;
        auto rm = row.globalMatch(m.captured(0));
        while (rm.hasNext()) {
            const QString rtxt = rm.next().captured(0);
            QStringList cells; bool any = false, head = rtxt.contains(QRegularExpression("<th\\b", opt));
            auto cm = cell.globalMatch(rtxt);
            while (cm.hasNext()) {
                QString c = cm.next().captured(1);
                c.replace(block, " "); c.remove(tag);
                c = decodeEntities(c).simplified().remove(QChar(0x1D)).remove(QChar(0x1E)).remove(QChar(0x1F));
                any = any || !c.isEmpty();
                cells << c;
            }
            if (any) rows << QString(QChar(head ? 0x1D : 0x1E)) + cells.join(QChar(0x1F));
        }
        for (const QString &r : rows) out += "<p>" + r.toHtmlEscaped() + "</p>";
    }
    out += html.mid(last);
    return out;
}
static QString attr(const QString &tag, const QString &name) {
    const auto m = QRegularExpression("\\b" + name + "\\s*=\\s*[\"']([^\"']*)[\"']").match(tag);
    return m.hasMatch() ? m.captured(1) : QString();
}
// Inline markup, kept as marks the reader turns back into styles (BooksLib.styled):
//   U+E000/U+E001 italic on/off, U+E002/U+E003 bold on/off,
//   U+E004 <n> U+E005 ... U+E006  a link (n: the number of its target in the book, empty for a web link),
//   U+E007 <n> U+E005             a link target (an element's id that some link points at).
static const QChar ITAL_ON(0xE000), ITAL_OFF(0xE001), BOLD_ON(0xE002), BOLD_OFF(0xE003), LINK_ON(0xE004), MARK_END(0xE005),
    LINK_OFF(0xE006), ANCHOR(0xE007);
static bool isWebLink(const QString &href) { return QRegularExpression("^[a-zA-Z][a-zA-Z0-9+.-]*:").match(href).hasMatch(); }
// a link's target as "file#id" (file: its path in the zip), relative to the file `path` the link is in
static QString linkKey(const QString &path, const QString &href) {
    const QString file = href.section('#', 0, 0), frag = href.contains('#') ? href.section('#', 1) : QString();
    const QString dir = path.contains('/') ? path.left(path.lastIndexOf('/') + 1) : QString();
    const QString f = file.isEmpty() ? path : QDir::cleanPath(dir + QUrl::fromPercentEncoding(file.toUtf8()));
    return frag.isEmpty() ? f : f + "#" + QUrl::fromPercentEncoding(frag.toUtf8());
}
static QString inlineMarks(const QString &html, const QString &path, const QHash<QString, int> &targets) {
    static const QRegularExpression tagRe("<(/?)\\s*([A-Za-z][A-Za-z0-9]*)([^>]*)>");
    QString out; out.reserve(html.size());
    QList<bool> links;                                    // open <a> elements: true when it is a link
    qsizetype last = 0;
    auto it = tagRe.globalMatch(html);
    while (it.hasNext()) {
        const auto m = it.next();
        out += html.mid(last, m.capturedStart() - last);
        last = m.capturedEnd();
        const bool close = !m.captured(1).isEmpty(), selfClose = m.captured(3).endsWith('/');
        const QString name = m.captured(2).toLower(), attrs = m.captured(3), tag = m.captured(0);
        if (!close) {
            QString id = attr(" " + attrs, "id");
            if (id.isEmpty() && name == "a") id = attr(" " + attrs, "name");
            if (!id.isEmpty()) { const int n = targets.value(path + "#" + id, -1); if (n >= 0) out += ANCHOR + QString::number(n) + MARK_END; }
        }
        if (name == "i" || name == "em" || name == "cite" || name == "var" || name == "dfn") {
            if (!selfClose) out += close ? ITAL_OFF : ITAL_ON;
        } else if (name == "b" || name == "strong") {
            if (!selfClose) out += close ? BOLD_OFF : BOLD_ON;
        } else if (name.size() == 2 && name[0] == 'h' && name[1] >= '1' && name[1] <= '6') {
            out += close ? BOLD_OFF + tag : tag + BOLD_ON;                  // headings in bold
        } else if (name == "a") {
            if (close) { if (!links.isEmpty() && links.takeLast()) out += LINK_OFF; }
            else if (!selfClose) {
                const QString href = attr(" " + attrs, "href");
                links << !href.isEmpty();
                if (!href.isEmpty()) {
                    const int n = isWebLink(href) ? -1 : targets.value(linkKey(path, href), -1);
                    out += LINK_ON + (n >= 0 ? QString::number(n) : QString()) + MARK_END;
                }
            }
        } else out += tag;
    }
    out += html.mid(last);
    return out;
}
static QString htmlToText(const QString &html, const QString &path, const QHash<QString, int> &targets) {
    const auto opt = QRegularExpression::CaseInsensitiveOption | QRegularExpression::DotMatchesEverythingOption;
    QString t = html;
    t.remove(QRegularExpression("<head\\b.*?</head>", opt));
    t.remove(QRegularExpression("<script\\b.*?</script>", opt));
    t.remove(QRegularExpression("<style\\b.*?</style>", opt));
    t.remove(QRegularExpression("<!--.*?-->", opt));
    t.remove(QChar(0x1D)); t.remove(QChar(0x1E)); t.remove(QChar(0x1F));
    t.remove(QRegularExpression("[\\x{E000}-\\x{E007}]"));                  // our marks only come from the markup
    t = inlineMarks(t, path, targets);
    if (targets.contains(path)) t.prepend(ANCHOR + QString::number(targets.value(path)) + MARK_END);
    t = tablesToText(t);
    // paragraph ends; <br> with attributes too (Calibre writes <br class="calibre1"/>), and <p>/<div> openings
    // (a <div> holding text and then a <p> would otherwise run together)
    t.replace(QRegularExpression("<br\\b[^>]*>|</\\s*(p|div|h[1-6]|li|tr|blockquote|section|dd|dt|pre)\\s*>|<(p|div|h[1-6]|li|blockquote|section)\\b[^>]*>", opt), "\n\n");
    t.remove(QRegularExpression("<[^>]*>", opt));
    return decodeEntities(t);
}
QString webEpubText(const QByteArray &zip, QString *title, QString *author) {
    const auto idx = zipIndex(zip);
    if (idx.isEmpty()) return {};
    const auto opt = QRegularExpression::CaseInsensitiveOption | QRegularExpression::DotMatchesEverythingOption;
    const QString cont = QString::fromUtf8(zipRead(zip, idx, "META-INF/container.xml"));
    const QString opfPath = attr(cont.mid(cont.indexOf("<rootfile")), "full-path");
    const QString opf = QString::fromUtf8(zipRead(zip, idx, opfPath));
    if (opfPath.isEmpty() || opf.isEmpty()) return {};
    auto m = QRegularExpression("<dc:title[^>]*>(.*?)</dc:title>", opt).match(opf);
    if (m.hasMatch()) *title = decodeEntities(m.captured(1)).simplified();
    m = QRegularExpression("<dc:creator[^>]*>(.*?)</dc:creator>", opt).match(opf);
    if (m.hasMatch()) *author = decodeEntities(m.captured(1)).simplified();
    QHash<QString, QString> manifest;
    auto it = QRegularExpression("<item\\b[^>]*>", opt).globalMatch(opf);
    while (it.hasNext()) { const QString tag = it.next().captured(0); manifest.insert(attr(tag, "id"), attr(tag, "href")); }
    const QString dir = opfPath.contains('/') ? opfPath.left(opfPath.lastIndexOf('/') + 1) : QString();
    // the spine's files, then every link target in them (so only targets get a mark)
    QList<QPair<QString, QString>> files;
    qsizetype size = 0;
    it = QRegularExpression("<itemref\\b[^>]*>", opt).globalMatch(opf);
    while (it.hasNext() && size < 60 * 1024 * 1024) {
        QString href = manifest.value(attr(it.next().captured(0), "idref"));
        if (href.isEmpty()) continue;
        href = QDir::cleanPath(dir + QUrl::fromPercentEncoding(href.section('#', 0, 0).toUtf8()));
        const QByteArray b = zipRead(zip, idx, href);
        if (b.isEmpty()) continue;
        files << qMakePair(href, QString::fromUtf8(b));
        size += b.size();
    }
    QHash<QString, int> targets;
    static const QRegularExpression aHref("<a\\b[^>]*>", QRegularExpression::CaseInsensitiveOption);
    for (const auto &f : files) {
        auto am = aHref.globalMatch(f.second);
        while (am.hasNext()) {
            const QString href = attr(am.next().captured(0), "href");
            if (href.isEmpty() || isWebLink(href)) continue;
            const QString key = linkKey(f.first, href);
            if (!targets.contains(key)) targets.insert(key, int(targets.size()));
        }
    }
    QString all;
    for (const auto &f : files) all += htmlToText(f.second, f.first, targets) + "\n\n";
    return webReflow(all);
}

// Plain PDF text: FlateDecode streams, BT..ET blocks, (string) operands. Fonts with custom
// encodings give garbage; the caller rejects results that do not look like text.
static QString pdfStreamText(const QByteArray &s) {
    QString out, cur;
    const int n = int(s.size());
    for (int i = 0; i < n; ++i) {
        const char c = s[i];
        if (c == '(') {
            int depth = 1; ++i;
            for (; i < n && depth > 0; ++i) {
                char d = s[i];
                if (d == '\\' && i + 1 < n) {
                    char e = s[++i];
                    if (e == 'n') cur += '\n'; else if (e == 'r' || e == 't' || e == 'b' || e == 'f') cur += ' ';
                    else if (e >= '0' && e <= '7') { int v = e - '0'; for (int k = 0; k < 2 && i + 1 < n && s[i + 1] >= '0' && s[i + 1] <= '7'; ++k) v = v * 8 + (s[++i] - '0'); cur += QChar(v & 0xff); }
                    else cur += QChar(uchar(e));
                } else if (d == '(') { ++depth; cur += '('; }
                else if (d == ')') { if (--depth > 0) cur += ')'; }
                else cur += QChar(uchar(d));
            }
            --i;
        } else if (c == '-' || (c >= '0' && c <= '9')) {
            int j = i; while (j < n && (s[j] == '-' || s[j] == '.' || (s[j] >= '0' && s[j] <= '9'))) ++j;
            if (j > i && !cur.isEmpty() && s.mid(i, j - i).toDouble() < -200) cur += ' ';
            i = j - 1;
        } else if (c == 'T' && i + 1 < n && (s[i + 1] == 'd' || s[i + 1] == 'D' || s[i + 1] == '*' || s[i + 1] == 'm')) { cur += '\n'; }
        else if (c == 'E' && i + 1 < n && s[i + 1] == 'T') { cur += '\n'; out += cur; cur.clear(); }
    }
    return out + cur;
}
QString webPdfText(const QByteArray &pdf) {
    QString all;
    int pos = 0;
    while (all.size() < 60 * 1024 * 1024) {
        int s = pdf.indexOf("stream", pos);
        if (s < 0) break;
        int d = s + 6;
        if (d < pdf.size() && pdf[d] == '\r') ++d;
        if (d < pdf.size() && pdf[d] == '\n') ++d;
        int e = pdf.indexOf("endstream", d);
        if (e < 0) break;
        const int dictStart = qMax(0, pdf.lastIndexOf("obj", s));
        const QByteArray dict = pdf.mid(dictStart, s - dictStart);
        pos = e + 9;
        QByteArray data;
        if (dict.contains("FlateDecode")) {
            if (!inflateData(reinterpret_cast<const uchar *>(pdf.constData()) + d, e - d, 0, &data, true)) continue;
        } else if (dict.contains("/Filter")) continue;
        else data = pdf.mid(d, e - d);
        if (!data.contains("BT")) continue;
        all += pdfStreamText(data) + "\n\n";
    }
    return webReflow(all);
}
