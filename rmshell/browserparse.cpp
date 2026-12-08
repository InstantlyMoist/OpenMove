#include "browserparse.h"
#include <QCoreApplication>
#include <QFile>
#include <QHash>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QSet>
#include <QStringConverter>
#include <QUrlQuery>
#include <cstdio>
#include <deque>
#include <functional>

namespace BrowserParse {

// ── entities ────────────────────────────────────────────────────────────────
QString decodeEntities(const QString &s) {
    if (!s.contains('&')) return s;
    static const QHash<QString, QString> named = {
        {"amp", "&"}, {"lt", "<"}, {"gt", ">"}, {"quot", "\""}, {"apos", "'"}, {"nbsp", " "}, {"ndash", "–"}, {"mdash", "—"},
        {"hellip", "…"}, {"lsquo", "‘"}, {"rsquo", "’"}, {"ldquo", "“"}, {"rdquo", "”"}, {"sbquo", "‚"}, {"bdquo", "„"},
        {"copy", "©"}, {"reg", "®"}, {"trade", "™"}, {"bull", "•"}, {"middot", "·"}, {"laquo", "«"}, {"raquo", "»"},
        {"times", "×"}, {"divide", "÷"}, {"deg", "°"}, {"plusmn", "±"}, {"euro", "€"}, {"pound", "£"}, {"yen", "¥"}, {"cent", "¢"},
        {"sect", "§"}, {"para", "¶"}, {"larr", "←"}, {"rarr", "→"}, {"uarr", "↑"}, {"darr", "↓"}, {"minus", "−"}, {"frac12", "½"},
        {"frac14", "¼"}, {"frac34", "¾"}, {"sup2", "²"}, {"sup3", "³"}, {"micro", "µ"}, {"shy", ""}, {"zwj", ""}, {"zwnj", ""},
        {"ensp", " "}, {"emsp", " "}, {"thinsp", " "}, {"dagger", "†"}, {"Dagger", "‡"}, {"permil", "‰"}, {"infin", "∞"}, {"ne", "≠"},
        {"le", "≤"}, {"ge", "≥"}, {"asymp", "≈"}, {"iexcl", "¡"}, {"iquest", "¿"}, {"szlig", "ß"},
        {"eacute", "é"}, {"egrave", "è"}, {"ecirc", "ê"}, {"euml", "ë"}, {"aacute", "á"}, {"agrave", "à"}, {"acirc", "â"}, {"auml", "ä"},
        {"aring", "å"}, {"atilde", "ã"}, {"ccedil", "ç"}, {"iacute", "í"}, {"icirc", "î"}, {"iuml", "ï"}, {"ntilde", "ñ"}, {"oacute", "ó"},
        {"ocirc", "ô"}, {"ouml", "ö"}, {"oslash", "ø"}, {"uacute", "ú"}, {"ucirc", "û"}, {"uuml", "ü"}, {"yacute", "ý"}, {"aelig", "æ"},
        {"Eacute", "É"}, {"Auml", "Ä"}, {"Ouml", "Ö"}, {"Uuml", "Ü"}, {"Aacute", "Á"}, {"Oacute", "Ó"}, {"Ccedil", "Ç"}};
    QString out;
    out.reserve(s.size());
    for (int i = 0; i < s.size(); i++) {
        if (s[i] != '&') { out += s[i]; continue; }
        int semi = -1;                                     // look only a few characters ahead (no quadratic scan)
        for (int j = i + 1; j < s.size() && j - i <= 10; j++) if (s[j] == ';') { semi = j; break; }
        if (semi < 0) { out += '&'; continue; }
        const QString name = s.mid(i + 1, semi - i - 1);
        QString rep;
        if (name.startsWith('#')) {
            bool ok = false;
            const uint cp = name.size() > 1 && (name[1] == 'x' || name[1] == 'X') ? name.mid(2).toUInt(&ok, 16) : name.mid(1).toUInt(&ok, 10);
            if (ok && cp > 0 && cp <= 0x10FFFF && !(cp >= 0xD800 && cp <= 0xDFFF)) {
                const char32_t c32 = cp == 0xA0 ? U' ' : char32_t(cp);
                rep = QString::fromUcs4(&c32, 1);
            } else { out += '&'; continue; }
        } else if (named.contains(name)) rep = named.value(name);
        else { out += '&'; continue; }
        out += rep;
        i = semi;
    }
    return out;
}

// ── body decoding ───────────────────────────────────────────────────────────
QString decodeBody(const QByteArray &body, const QString &contentType, bool sniffMeta) {
    QString cs;
    const QRegularExpressionMatch hm = QRegularExpression("charset\\s*=\\s*[\"']?([\\w:.-]+)", QRegularExpression::CaseInsensitiveOption).match(contentType);
    if (hm.hasMatch()) cs = hm.captured(1);
    if (body.startsWith("\xEF\xBB\xBF")) return QString::fromUtf8(body.mid(3));
    if (body.startsWith("\xFF\xFE") || body.startsWith("\xFE\xFF")) { QStringDecoder d(QStringDecoder::Utf16); return d(body); }
    if (cs.isEmpty() && sniffMeta) {
        const QString head = QString::fromLatin1(body.left(4096));
        const QRegularExpressionMatch mm = QRegularExpression("<meta[^>]+charset\\s*=\\s*[\"']?([\\w:.-]+)", QRegularExpression::CaseInsensitiveOption).match(head);
        if (mm.hasMatch()) cs = mm.captured(1);
    }
    cs = cs.toLower();
    if (cs.isEmpty() || cs == "utf-8" || cs == "utf8") {
        QStringDecoder d(QStringDecoder::Utf8);
        const QString r = d(body);
        return d.hasError() && cs.isEmpty() ? QString::fromLatin1(body) : r;
    }
    if (cs == "latin1" || cs == "us-ascii" || cs == "ascii") return QString::fromLatin1(body);
    if (cs == "iso-8859-1" || cs == "iso8859-1") cs = "windows-1252";   // browsers treat these as windows-1252
    if (cs == "windows-1252" || cs == "cp1252") {
        // built-in table for 0x80-0x9F so quotes and dashes work even without ICU
        static const ushort hi[32] = { 0x20AC, 0x81, 0x201A, 0x0192, 0x201E, 0x2026, 0x2020, 0x2021, 0x02C6, 0x2030, 0x0160, 0x2039, 0x0152, 0x8D, 0x017D, 0x8F,
                                       0x90, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014, 0x02DC, 0x2122, 0x0161, 0x203A, 0x0153, 0x9D, 0x017E, 0x0178 };
        QString r = QString::fromLatin1(body);
        for (QChar &c : r) if (c.unicode() >= 0x80 && c.unicode() <= 0x9F) c = QChar(hi[c.unicode() - 0x80]);
        return r;
    }
    if (auto enc = QStringConverter::encodingForName(cs.toUtf8().constData())) { QStringDecoder d(*enc); return d(body); }
    QStringDecoder d(cs.toUtf8().constData());
    if (d.isValid()) return d(body);
    return QString::fromUtf8(body);
}

// ── tiny DOM ────────────────────────────────────────────────────────────────
namespace {
struct Node {
    QString tag, text;                // text nodes: tag is empty
    QHash<QString, QString> attr;
    QList<Node *> kids;
    Node *parent = nullptr;
};

static const QSet<QString> kVoid = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "param", "source", "track", "wbr"};

class Tree {
public:
    Node *root;
    explicit Tree(const QString &s) { m_nodes.emplace_back(); root = &m_nodes.back(); root->tag = "#root"; build(s); }
private:
    std::deque<Node> m_nodes;
    QList<Node *> m_stack;
    Node *cur() { return m_stack.isEmpty() ? root : m_stack.last(); }
    Node *make(const QString &tag) {
        m_nodes.emplace_back(); Node *n = &m_nodes.back(); n->tag = tag; n->parent = cur(); cur()->kids << n; return n;
    }
    void addText(const QString &t) { if (t.isEmpty()) return; Node *n = make(QString()); n->text = t; }
    void popTo(const QString &tag, const QSet<QString> &stops) {       // close the nearest open <tag> (not past a stop element)
        for (int i = m_stack.size() - 1; i >= 0; i--) {
            if (m_stack[i]->tag == tag) { while (m_stack.size() > i) m_stack.removeLast(); return; }
            if (stops.contains(m_stack[i]->tag)) return;
        }
    }
    void closeTag(const QString &tag) {
        for (int i = m_stack.size() - 1; i >= 0; i--)
            if (m_stack[i]->tag == tag) { while (m_stack.size() > i) m_stack.removeLast(); return; }
    }
    void openTag(const QString &tag, const QHash<QString, QString> &attr, bool selfClose) {
        static const QSet<QString> closesP = {"div", "ul", "ol", "table", "h1", "h2", "h3", "h4", "h5", "h6", "pre", "blockquote", "hr", "form",
            "section", "article", "aside", "header", "footer", "nav", "main", "dl", "figure", "p", "address", "fieldset", "details"};
        static const QSet<QString> listStops = {"ul", "ol", "table", "div", "blockquote"};
        if (tag == "li") popTo("li", listStops);
        else if (tag == "dt" || tag == "dd") { popTo("dt", {"dl", "table"}); popTo("dd", {"dl", "table"}); }
        else if (tag == "tr") { popTo("td", {"table", "tr"}); popTo("th", {"table", "tr"}); popTo("tr", {"table"}); }
        else if (tag == "td" || tag == "th") { popTo("td", {"table", "tr"}); popTo("th", {"table", "tr"}); }
        else if (tag == "tbody" || tag == "thead" || tag == "tfoot") { popTo("tr", {"table"}); popTo("tbody", {"table"}); popTo("thead", {"table"}); popTo("tfoot", {"table"}); }
        else if (tag == "option") popTo("option", {"select"});
        if (closesP.contains(tag) && !m_stack.isEmpty() && m_stack.last()->tag == "p") m_stack.removeLast();
        Node *n = make(tag);
        n->attr = attr;
        if (!selfClose && !kVoid.contains(tag) && m_stack.size() < 300) m_stack << n;
    }
    void build(const QString &s) {
        const int n = s.size();
        int i = 0;
        while (i < n) {
            if (s[i] != '<') {
                int j = s.indexOf('<', i); if (j < 0) j = n;
                addText(decodeEntities(s.mid(i, j - i)));
                i = j; continue;
            }
            if (s.mid(i, 4) == "<!--") {
                int e = s.indexOf("-->", i + 4); i = e < 0 ? n : e + 3; continue;
            }
            if (i + 1 < n && (s[i + 1] == '!' || s[i + 1] == '?')) { int e = s.indexOf('>', i); i = e < 0 ? n : e + 1; continue; }
            if (i + 1 < n && s[i + 1] == '/') {
                int e = s.indexOf('>', i); if (e < 0) e = n - 1;
                QString name = s.mid(i + 2, e - i - 2).trimmed().toLower();
                static const QRegularExpression tagEndRe("[\\s/]");
                const int sp = name.indexOf(tagEndRe); if (sp >= 0) name.truncate(sp);
                if (!name.isEmpty()) closeTag(name);
                i = e + 1; continue;
            }
            if (i + 1 >= n || !s[i + 1].isLetter()) { addText("<"); i++; continue; }
            // start tag
            int j = i + 1;
            while (j < n && !s[j].isSpace() && s[j] != '>' && s[j] != '/') j++;
            const QString tag = s.mid(i + 1, j - i - 1).toLower();
            QHash<QString, QString> attr;
            bool selfClose = false;
            while (j < n && s[j] != '>') {
                if (s[j].isSpace()) { j++; continue; }
                if (s[j] == '/') { selfClose = true; j++; continue; }
                selfClose = false;
                int k = j;
                while (k < n && !s[k].isSpace() && s[k] != '=' && s[k] != '>' && s[k] != '/') k++;
                const QString an = s.mid(j, k - j).toLower();
                j = k;
                while (j < n && s[j].isSpace()) j++;
                QString av;
                if (j < n && s[j] == '=') {
                    j++;
                    while (j < n && s[j].isSpace()) j++;
                    if (j < n && (s[j] == '"' || s[j] == '\'')) {
                        const QChar q = s[j]; int e = s.indexOf(q, j + 1); if (e < 0) e = n;
                        av = s.mid(j + 1, e - j - 1); j = e + 1;
                    } else {
                        int e = j; while (e < n && !s[e].isSpace() && s[e] != '>') e++;
                        av = s.mid(j, e - j); j = e;
                    }
                }
                if (!an.isEmpty() && !attr.contains(an)) attr.insert(an, decodeEntities(av));
            }
            i = j < n ? j + 1 : n;
            openTag(tag, attr, selfClose);
            if (tag == "script" || tag == "style" || tag == "textarea" || tag == "title") {
                int e = s.indexOf("</" + tag, i, Qt::CaseInsensitive);
                if (e < 0) e = n;
                if (tag == "title" || tag == "textarea") addText(decodeEntities(s.mid(i, e - i)));
                int g = s.indexOf('>', e); i = g < 0 ? n : g + 1;
                closeTag(tag);
            }
        }
    }
};

// ── conversion ──────────────────────────────────────────────────────────────
static int textLen(const Node *n) {
    if (n->tag.isEmpty()) return n->text.simplified().size();
    if (n->tag == "script" || n->tag == "style" || n->tag == "noscript" || n->tag == "svg") return 0;
    int t = 0; for (const Node *k : n->kids) t += textLen(k);
    return t;
}
static void findAll(Node *n, const QString &tag, QList<Node *> &out) {
    if (n->tag == tag) out << n;
    for (Node *k : n->kids) findAll(k, tag, out);
}
static Node *findFirst(Node *n, const QString &tag) {
    if (n->tag == tag) return n;
    for (Node *k : n->kids) if (Node *r = findFirst(k, tag)) return r;
    return nullptr;
}
static QString plainText(const Node *n) {        // for <pre>: whitespace kept
    if (n->tag.isEmpty()) return n->text;
    if (n->tag == "br") return "\n";
    if (n->tag == "script" || n->tag == "style") return QString();
    QString r; for (const Node *k : n->kids) r += plainText(k);
    return r;
}
static QString labelText(const Node *n) {        // label caption without the options of a nested <select>
    if (n->tag.isEmpty()) return n->text;
    if (n->tag == "select" || n->tag == "textarea" || n->tag == "script" || n->tag == "style") return QString();
    QString r; for (const Node *k : n->kids) r += labelText(k);
    return r.simplified();
}
static bool isField(const Node *n) { return n->tag == "input" || n->tag == "select" || n->tag == "textarea"; }
static bool hasField(const Node *n) {
    if (isField(n)) return true;
    for (const Node *k : n->kids) if (hasField(k)) return true;
    return false;
}
static QString stripMarkup(const QString &s) { static const QRegularExpression tagRe("<[^>]*>"); return QString(s).remove(tagRe); }

class Conv {
public:
    Conv(const QUrl &base, bool reader) : m_base(base), m_reader(reader) {}
    QVariantList blocks;
    QStringList links;
    QVariantList images;
    QString title;
    int formCount() const { return int(m_forms.size()); }
    QVariantList formList() const {
        QVariantList out;
        for (const Form &f : m_forms) out << QVariantMap{{"action", f.action}, {"method", f.method}, {"fields", f.fields}};
        return out;
    }

    void run(Node *root) {
        // label[for] -> input id, so the label text becomes the field's caption instead of a loose paragraph
        QSet<QString> ids;
        std::function<void(Node *)> collect = [&](Node *n) { if (isField(n) && n->attr.contains("id")) ids << n->attr.value("id"); for (Node *k : n->kids) collect(k); };
        collect(root);
        QList<Node *> labels; findAll(root, "label", labels);
        for (Node *l : labels) if (ids.contains(l->attr.value("for"))) m_labelFor.insert(l->attr.value("for"), labelText(l));
        Node *body = findFirst(root, "body");
        Node *top = body ? body : root;
        m_scope = top;
        if (m_reader && !usefulForm(top)) top = pickMain(top);
        walk(top);
        flush();
    }
private:
    struct Form { QString action, method; QVariantList fields; };
    QUrl m_base;
    bool m_reader;
    Node *m_scope = nullptr;
    QString m_cur;
    QStringList m_open;                 // open inline wrappers, e.g. "<b>", "<a href=\"L3\">"
    bool m_lastSpace = true;
    int m_plain = 0;
    QString m_type = "p", m_prefix;
    int m_indent = 0, m_quote = 0, m_suppress = 0;
    QList<int> m_lists;                 // -1 = ul, n = next number of an ol
    QHash<QString, int> m_linkIdx;
    QList<Form> m_forms;
    int m_form = -1;
    QHash<QString, QString> m_labelFor;
    QStringList m_labelStack;

    bool usefulForm(Node *body) {         // login pages: keep the forms (and the text around them) even in reader mode
        QList<Node *> fs; findAll(body, "form", fs);
        for (Node *f : fs) {
            if (f->attr.value("role") == "search" || f->attr.value("class").contains("search", Qt::CaseInsensitive)) continue;
            QStringList kinds; std::function<void(Node *)> g = [&](Node *n) {
                if (n->tag == "input") kinds << n->attr.value("type", "text").toLower();
                else if (n->tag == "select") kinds << "select"; else if (n->tag == "textarea") kinds << "text";
                for (Node *k : n->kids) g(k); };
            g(f);
            int visible = 0; bool strong = false;
            for (const QString &k : kinds) { if (k == "hidden") continue; visible++; if (k == "password" || k == "checkbox" || k == "radio") strong = true; }
            if (visible > 0 && (strong || textLen(body) < 4000)) return true;
        }
        return false;
    }
    Node *pickMain(Node *body) {
        QList<Node *> arts; findAll(body, "article", arts);
        int total = 0, best = 0; Node *bn = nullptr;
        for (Node *a : arts) { const int t = textLen(a); total += t; if (t > best) { best = t; bn = a; } }
        if (bn && best >= 250 && best * 2 >= total) return bn;
        QList<Node *> mains; findAll(body, "main", mains);
        for (Node *m : mains) if (textLen(m) >= 250) return m;
        std::function<Node *(Node *)> byRole = [&](Node *n) -> Node * {
            if (n->attr.value("role") == "main" && textLen(n) >= 250) return n;
            for (Node *k : n->kids) if (Node *r = byRole(k)) return r;
            return nullptr;
        };
        if (Node *r = byRole(body)) return r;
        return body;
    }
    static bool junkToken(const QString &t) {
        static const QSet<QString> j = {"cookie", "cookies", "cookie-banner", "cookie-notice", "cookie-consent", "cookiebanner", "cookienotice", "consent", "gdpr",
            "onetrust-consent-sdk", "cc-window", "popup", "modal", "newsletter", "newsletter-signup", "sidebar", "breadcrumb", "breadcrumbs", "share", "share-buttons",
            "sharing", "social", "social-share", "social-links", "advert", "advertisement", "ad", "ads", "adsbygoogle", "promo", "toc", "navbox", "navbox-inner", "vertical-navbox",
            "mw-editsection", "reference", "references", "reflist", "mw-references-wrap", "noprint", "metadata", "printfooter", "catlinks", "mw-jump-link", "vector-toc",
            "vector-toc-landmark", "vector-header", "vector-page-toolbar", "vector-sticky-header", "sistersitebox", "infobox", "ambox", "navigation", "mw-panel", "mw-head",
            "skip-link", "skiplink", "sr-only", "visually-hidden", "screen-reader-text", "a11y-skip", "comments", "comment-list", "related-posts", "mw-authority-control", "vector-dropdown", "vector-menu", "vector-menu-content", "mw-portlet", "mw-portlet-lang", "mw-indicators", "mw-footer", "interlanguage-link", "mw-cite-backlink"};
        return j.contains(t);
    }
    bool insideChosen(const Node *n) const {      // a <header> inside <article>/<main> is the article's own heading
        for (const Node *p = n->parent; p; p = p->parent) if (p->tag == "article" || p->tag == "main") return true;
        return false;
    }
    bool dropped(const Node *n) const {
        const QString &t = n->tag;
        static const QSet<QString> always = {"script", "style", "noscript", "svg", "template", "head", "iframe", "object", "embed", "canvas", "audio", "video",
            "dialog", "map", "datalist", "meta", "link", "title", "base", "option"};
        if (always.contains(t)) return true;
        if (n->attr.contains("hidden")) return true;
        if (n->attr.value("aria-hidden") == "true" && t != "body") return true;
        const QString st = n->attr.value("style");
        static const QRegularExpression hideRe("display\\s*:\\s*none|visibility\\s*:\\s*hidden");
        if (!st.isEmpty() && hideRe.match(st).hasMatch()) return true;
        const QString cls = n->attr.value("class").toLower();
        if (cls.contains("sr-only") || cls.contains("visually-hidden") || cls.contains("skip-link") || cls.contains("screen-reader")) return true;
        if (!m_reader) return false;
        if (t == "nav" || t == "footer" || t == "aside" || t == "menu") return true;
        if (t == "header" && !insideChosen(n) && !hasField(n)) return true;
        const QString role = n->attr.value("role");
        if (role == "navigation" || role == "banner" || role == "contentinfo" || role == "complementary" || role == "search" || role == "dialog" || role == "alert") return true;
        for (const QString &c : cls.simplified().split(' ', Qt::SkipEmptyParts)) if (junkToken(c)) return true;
        const QString id = n->attr.value("id").toLower();
        if (!id.isEmpty() && (junkToken(id) || id.startsWith("cookie") || id.startsWith("onetrust"))) return true;
        return false;
    }

    // inline buffer
    void addText(const QString &t) {
        if (m_suppress > 0) return;
        for (QChar c : t) {
            if (c.isSpace() || c == QChar(0x200B) || c == QChar(0xAD)) { if (!m_lastSpace) { m_cur += ' '; m_lastSpace = true; } continue; }
            if (c == '&') m_cur += "&amp;"; else if (c == '<') m_cur += "&lt;"; else if (c == '>') m_cur += "&gt;"; else m_cur += c;
            m_lastSpace = false; m_plain++;
        }
    }
    static QString closer(const QString &open) { static const QRegularExpression re("[ >]"); return "</" + open.mid(1, open.indexOf(re, 1) - 1) + ">"; }
    void flush() {
        if (m_plain > 0) {
            QString t = m_cur;
            for (int i = m_open.size() - 1; i >= 0; i--) t += closer(m_open[i]);
            static const QRegularExpression trailRe("(\\s|<br>)+((</[a-z]+>)*)$"), leadRe("^((<[a-z][^>]*>)*)\\s+");
            t.replace(trailRe, "\\2");      // trailing blanks
            t.replace(leadRe, "\\1");
            QString type = m_type;
            if (type == "p" && m_quote > 0) type = "quote";
            QVariantMap b{{"type", type}, {"text", m_prefix + t}};
            if (m_indent > 0) b.insert("indent", m_indent);
            blocks << b;
        }
        m_cur = m_open.join(QString());
        m_plain = 0; m_lastSpace = true;
        m_prefix.clear();
        if (m_type == "li") m_type = "p";
    }
    void emitBlock(const QVariantMap &b) { flush(); blocks << b; }

    QString resolve(const QString &href) const {
        const QString h = href.trimmed();
        if (h.isEmpty() || h.startsWith('#')) return QString();
        const QUrl u = m_base.resolved(QUrl(h, QUrl::TolerantMode));
        const QString sc = u.scheme();
        if (!u.isValid() || (sc != "http" && sc != "https")) return QString();
        return u.toString(QUrl::FullyEncoded);
    }
    QString resolveImg(const QString &src) const {
        const QString h = src.trimmed();
        if (h.isEmpty() || h.startsWith("data:")) return QString();
        const QUrl u = m_base.resolved(QUrl(h, QUrl::TolerantMode));
        const QString sc = u.scheme();
        if (!u.isValid() || !(sc == "http" || sc == "https" || (sc == "file" && m_base.scheme() == "file"))) return QString();
        return u.toString(QUrl::FullyEncoded);
    }
    int linkIndex(const QString &url) {
        auto it = m_linkIdx.find(url);
        if (it != m_linkIdx.end()) return it.value();
        links << url; m_linkIdx.insert(url, links.size() - 1);
        return links.size() - 1;
    }
    void wrap(Node *n, const QString &open) {
        m_cur += open; m_open << open;
        kids(n);
        m_open.removeLast(); m_cur += closer(open);
    }
    void kids(Node *n) { for (Node *k : n->kids) walk(k); }
    bool hasBlockKids(Node *n) {
        static const QSet<QString> blk = {"p", "div", "table", "ul", "ol", "h1", "h2", "h3", "h4", "h5", "h6", "pre", "blockquote", "hr", "section", "article", "dl", "img", "form", "figure", "input", "select", "button", "textarea"};
        for (Node *k : n->kids) if (blk.contains(k->tag) || hasBlockKids(k)) return true;
        return false;
    }
    QString inlineOf(Node *n) {       // text of an element as one inline run (table cells)
        const QString sc = m_cur, sp = m_prefix; const QStringList so = m_open; const bool sl = m_lastSpace; const int spl = m_plain;
        m_cur.clear(); m_open.clear(); m_lastSpace = true; m_plain = 0;
        kids(n);
        QString r = m_cur.trimmed();
        const bool empty = stripMarkup(r).trimmed().isEmpty();
        m_cur = sc; m_prefix = sp; m_open = so; m_lastSpace = sl; m_plain = spl;
        return empty ? QString() : r;
    }

    // ── forms ──
    int addField(const QString &kind, const QString &name, const QString &value, bool checked, const QVariantList &options = QVariantList()) {
        QVariantMap f{{"name", name}, {"kind", kind}, {"value", value}, {"checked", checked}};
        if (!options.isEmpty()) f.insert("options", options);
        m_forms[m_form].fields << f;
        return int(m_forms[m_form].fields.size()) - 1;
    }
    QString labelFor(Node *n) const {
        const QString id = n->attr.value("id");
        if (!id.isEmpty() && m_labelFor.contains(id)) return m_labelFor.value(id);
        if (!m_labelStack.isEmpty() && !m_labelStack.last().isEmpty()) return m_labelStack.last();
        if (!n->attr.value("aria-label").isEmpty()) return n->attr.value("aria-label").simplified();
        return n->attr.value("title").simplified();
    }
    void fieldBlock(const QString &kind, int fi, const QString &name, const QString &label, const QString &hint, const QString &value, const QVariantList &options = QVariantList(), bool checked = false) {
        flush();
        QVariantMap b{{"type", "field"}, {"kind", kind}, {"form", m_form}, {"fi", fi}, {"name", name}, {"label", label}, {"hint", hint}, {"value", value}, {"checked", checked}};
        if (!options.isEmpty()) b.insert("options", options);
        blocks << b;
    }
    void formControl(Node *n) {
        if (m_form < 0) return;
        const QString t = n->tag, name = n->attr.value("name");
        if (t == "input") {
            const QString type = n->attr.value("type", "text").toLower();
            const QString value = n->attr.value("value");
            if (type == "hidden") { addField("hidden", name, value, false); return; }
            if (type == "submit" || type == "image" || type == "button" || type == "reset") {
                if (type == "button" || type == "reset") return;     // needs JavaScript
                const QString label = type == "image" ? (n->attr.value("alt").isEmpty() ? "Submit" : n->attr.value("alt")) : (value.isEmpty() ? "Submit" : value);
                fieldBlock("submit", addField("submit", name, value, false), name, label, QString(), value);
                return;
            }
            if (type == "checkbox" || type == "radio") {
                QString label = labelFor(n); if (label.isEmpty()) label = value.isEmpty() ? name : value;
                const bool on = n->attr.contains("checked");
                const int fi = addField(type, name, value.isEmpty() ? "on" : value, on);
                fieldBlock(type, fi, name, label, QString(), value.isEmpty() ? "on" : value, QVariantList(), on);
                return;
            }
            static const QSet<QString> okTypes = {"text", "password", "email", "number", "tel", "url", "search"};
            const QString kind = okTypes.contains(type) ? type : "text";
            if (!okTypes.contains(type) && type != "date" && type != "time" && type != "datetime-local") return;      // file, range, color...: can't do
            fieldBlock(kind, addField(kind, name, value, false), name, labelFor(n), n->attr.value("placeholder").simplified(), value);
        } else if (t == "textarea") {
            const QString v = plainText(n);
            fieldBlock("text", addField("text", name, v, false), name, labelFor(n), n->attr.value("placeholder").simplified(), v);
        } else if (t == "select") {
            QVariantList opts; QString sel; bool have = false;
            std::function<void(Node *)> g = [&](Node *x) {
                if (x->tag == "option") {
                    const QString text = plainText(x).simplified(), v = x->attr.contains("value") ? x->attr.value("value") : text;
                    opts << QVariantMap{{"v", v}, {"t", text.isEmpty() ? v : text}};
                    if (!have && x->attr.contains("selected")) { sel = v; have = true; }
                }
                for (Node *k : x->kids) g(k);
            };
            g(n);
            if (opts.isEmpty()) return;
            if (!have) sel = opts.first().toMap().value("v").toString();
            fieldBlock("select", addField("select", name, sel, false, opts), name, labelFor(n), QString(), sel, opts);
        }
    }

    void walk(Node *n) {
        if (blocks.size() > 2500) return;
        if (n->tag.isEmpty()) { addText(n->text); return; }
        if (dropped(n)) { return; }
        const QString &t = n->tag;
        static const QSet<QString> blockTags = {"p", "div", "section", "article", "main", "header", "footer", "nav", "aside", "figure", "figcaption", "fieldset",
            "address", "details", "summary", "dl", "center", "body", "html", "#root", "caption", "thead", "tbody", "tfoot", "table", "tr", "td", "th", "legend", "hgroup", "menu"};
        if (t == "a") {
            const QString u = resolve(n->attr.value("href"));
            if (u.isEmpty()) { kids(n); return; }
            wrap(n, QString("<a href=\"L%1\">").arg(linkIndex(u)));
        }
        else if (t == "b" || t == "strong") wrap(n, "<b>");
        else if (t == "i" || t == "em" || t == "cite" || t == "dfn" || t == "var") wrap(n, "<i>");
        else if (t == "u" || t == "ins") wrap(n, "<u>");
        else if (t == "br") { if (m_plain > 0) { m_cur += "<br>"; m_lastSpace = true; } }
        else if (t == "wbr") {}
        else if (t == "img") image(n);
        else if (t == "hr") { emitBlock({{"type", "hr"}, {"text", ""}}); }
        else if (t == "form") {
            flush();
            const int saved = m_form;
            QString action = n->attr.value("action").trimmed();
            const QString u = action.isEmpty() ? m_base.toString(QUrl::FullyEncoded) : m_base.resolved(QUrl(action, QUrl::TolerantMode)).toString(QUrl::FullyEncoded);
            m_forms << Form{u, n->attr.value("method", "get").toLower() == "post" ? "post" : "get", {}};
            m_form = int(m_forms.size()) - 1;
            kids(n); flush();
            m_form = saved;
        }
        else if (t == "label") {
            const bool wraps = hasField(n);
            if (!wraps && !m_labelFor.contains(n->attr.value("for"))) { kids(n); return; }
            m_labelStack << (wraps ? labelText(n) : QString()); m_suppress++;
            kids(n);
            m_suppress--; m_labelStack.removeLast();
        }
        else if (isField(n)) { const int sv = m_suppress; m_suppress = 0; formControl(n); m_suppress = sv; }
        else if (t == "button") {
            if (m_form < 0 || n->attr.value("type", "submit").toLower() != "submit") return;
            QString label = plainText(n).simplified(); if (label.isEmpty()) label = n->attr.value("value");
            if (label.isEmpty()) label = "Submit";
            const QString name = n->attr.value("name"), v = n->attr.value("value");
            fieldBlock("submit", addField("submit", name, v, false), name, label, QString(), v);
        }
        else if (t == "pre") {
            flush();
            QString p = plainText(n);
            p.replace("\r", "");
            while (p.startsWith('\n')) p.remove(0, 1);
            while (p.endsWith('\n') || p.endsWith(' ')) p.chop(1);
            if (p.size() > 20000) p = p.left(20000) + "\n…";
            if (!p.trimmed().isEmpty()) blocks << QVariantMap{{"type", "pre"}, {"text", p}};
        }
        else if (t.size() == 2 && t[0] == 'h' && t[1] >= '1' && t[1] <= '6') {
            flush();
            const QString sv = m_type; m_type = t[1] == '1' ? "h1" : t[1] == '2' ? "h2" : "h3";
            const int si = m_indent; m_indent = 0;
            kids(n); flush();
            m_type = sv; m_indent = si;
        }
        else if (t == "ul" || t == "ol") {
            flush(); m_lists << (t == "ol" ? 1 : -1);
            const int si = m_indent; m_indent = qMin(3, int(m_lists.size()) - 1);
            kids(n); flush();
            m_lists.removeLast(); m_indent = si;
        }
        else if (t == "li") {
            flush();
            m_type = "li";
            if (m_lists.isEmpty() || m_lists.last() < 0) m_prefix = "• ";
            else { m_prefix = QString::number(m_lists.last()) + ". "; m_lists.last()++; }
            kids(n); flush();
            m_type = "p";
        }
        else if (t == "blockquote") { flush(); m_quote++; kids(n); flush(); m_quote--; }
        else if (t == "dt") { flush(); wrap(n, "<b>"); flush(); }
        else if (t == "dd") { flush(); const int si = m_indent; m_indent = qMax(m_indent, 1); kids(n); flush(); m_indent = si; }
        else if (t == "tr") {
            if (hasBlockKids(n)) { flush(); kids(n); flush(); return; }
            flush();
            QStringList cells;
            for (Node *c : n->kids) {
                if (c->tag != "td" && c->tag != "th") continue;
                const QString cell = inlineOf(c);
                if (!cell.isEmpty()) cells << (c->tag == "th" ? "<b>" + cell + "</b>" : cell);
            }
            if (cells.size() == 1) blocks << QVariantMap{{"type", "p"}, {"text", cells[0]}};
            else if (cells.size() > 1) blocks << QVariantMap{{"type", "tr"}, {"text", cells.join("  |  ")}};
        }
        else if (blockTags.contains(t)) {
            if (t == "caption" || t == "figcaption") { flush(); wrap(n, "<i>"); flush(); return; }
            flush(); kids(n); flush();
        }
        else kids(n);
    }
    void image(Node *n) {
        QString src = n->attr.value("src");
        if (src.isEmpty() || src.startsWith("data:")) { src = n->attr.value("data-src"); }
        const int w = n->attr.value("width").toInt(), h = n->attr.value("height").toInt();
        const QString alt = n->attr.value("alt").simplified();
        const QString u = resolveImg(src);
        if (u.isEmpty() || u.contains(".svg", Qt::CaseInsensitive)) return;
        if ((w > 0 && w < 60) || (h > 0 && h < 40)) return;           // icons, tracking pixels
        flush();
        QVariantMap b{{"type", "img"}, {"text", alt}, {"src", u}};
        if (w > 0) b.insert("w", w);
        if (h > 0) b.insert("h", h);
        blocks << b;
    }
};
}   // namespace

QVariantMap htmlToDoc(const QString &html, const QUrl &base, bool reader) {
    Tree tree(html);
    QUrl b = base;
    if (Node *bn = findFirst(tree.root, "base")) {
        const QString h = bn->attr.value("href");
        const QUrl u = base.resolved(QUrl(h, QUrl::TolerantMode));
        if (!h.isEmpty() && u.isValid()) b = u;
    }
    Conv c(b, reader);
    c.run(tree.root);
    QString title;
    if (Node *t = findFirst(tree.root, "title")) title = plainText(t).simplified();
    // drop leading/trailing/duplicate rules
    QVariantList out;
    for (const QVariant &v : c.blocks) {
        const bool hr = v.toMap().value("type") == "hr";
        if (hr && (out.isEmpty() || out.last().toMap().value("type") == "hr")) continue;
        out << v;
    }
    while (!out.isEmpty() && out.last().toMap().value("type") == "hr") out.removeLast();
    int chars = 0;
    for (const QVariant &v : out) {
        const QVariantMap m = v.toMap(); const QString ty = m.value("type").toString();
        if (ty != "img" && ty != "hr") chars += stripMarkup(m.value("text").toString()).size();
        if (ty == "h1" && title.isEmpty()) title = stripMarkup(m.value("text").toString());
    }
    QVariantList imgs;
    QSet<QString> seen;
    for (int i = 0; i < out.size(); i++) {
        const QVariantMap m = out[i].toMap();
        if (m.value("type") == "img" && !seen.contains(m.value("src").toString())) { seen << m.value("src").toString(); imgs << QVariantMap{{"block", i}, {"src", m.value("src")}}; }
    }
    QList<Node *> scripts; findAll(tree.root, "script", scripts);
    bool needsJs = false;
    if (c.formCount() == 0 && c.links.size() < 2 && chars < 200 && !scripts.isEmpty()) {
        needsJs = true;
        out << QVariantMap{{"type", "note"}, {"text", "This page needs JavaScript, which this browser can't run."}};
    }
    return {{"title", title}, {"blocks", out}, {"links", c.links}, {"images", imgs}, {"forms", c.formList()}, {"chars", chars}, {"needsJs", needsJs}};
}

QVariantMap textDoc(const QString &text, const QString &title) {
    QString t = text; t.replace("\r\n", "\n");
    if (t.size() > 200000) t = t.left(200000) + "\n…";
    const QVariantList blocks{QVariantMap{{"type", "pre"}, {"text", t}}};
    return {{"title", title}, {"blocks", blocks}, {"links", QStringList()}, {"images", QVariantList()}, {"forms", QVariantList()}, {"chars", int(t.size())}};
}
QVariantMap noteDoc(const QString &message) {
    return {{"title", QString()}, {"blocks", QVariantList{QVariantMap{{"type", "note"}, {"text", message}}}}, {"links", QStringList()}, {"images", QVariantList()}, {"forms", QVariantList()}, {"chars", 0}};
}

// ── the small web: Gopher and Gemini ────────────────────────────────────────
// emoji (the tablet's fonts have none, they'd show as empty boxes), with their joiners and variation selectors
static QString noEmoji(const QString &s) {
    QString out; out.reserve(s.size());
    const QList<uint> cps = s.toUcs4();
    for (uint c : cps) {
        if ((c >= 0x1F000 && c <= 0x1FAFF) || c == 0xFE0F || c == 0x200D || (c >= 0x1F1E6 && c <= 0x1F1FF) || (c >= 0xE0020 && c <= 0xE007F)) continue;
        out += QString::fromUcs4(reinterpret_cast<const char32_t *>(&c), 1);
    }
    return out.contains("  ") ? out.replace(QRegularExpression("(\\S)  +(\\S)"), "\\1 \\2") : out;
}
static QString escHtml(const QString &s) { QString t = noEmoji(s).trimmed(); return t.replace('&', "&amp;").replace('<', "&lt;").replace('>', "&gt;"); }

QString gopherUrl(const QString &host, int port, QChar type, const QString &selector) {
    QString u = "gopher://" + host + (port > 0 && port != 70 ? ":" + QString::number(port) : QString()) + "/" + type;
    return u + QString::fromLatin1(QUrl::toPercentEncoding(selector, "/-._~:@!$'()*+,;="));
}

QVariantMap gopherMenu(const QByteArray &body, const QUrl &base) {
    QVariantList blocks; QStringList links;
    QStringList info;                                   // consecutive info lines: one monospaced block (keeps ASCII art)
    int chars = 0;
    // ASCII art and tables stay monospaced; plain prose becomes paragraphs that wrap at words
    static const QRegularExpression gap("\\S {3,}\\S"), art("[|_/\\\\=*#+~<>^-]{3,}");
    auto prose = [](const QStringList &ls) {
        for (const QString &l : ls) if (l.contains(gap) || l.contains(art) || l.startsWith("  ")) return false;
        return true;
    };
    auto flush = [&]() {
        while (!info.isEmpty() && info.last().trimmed().isEmpty()) info.removeLast();
        while (!info.isEmpty() && info.first().trimmed().isEmpty()) info.removeFirst();
        QStringList group;                              // paragraphs (split at blank lines), each judged on its own
        auto out = [&]() {
            if (group.isEmpty()) return;
            if (prose(group)) { const QString t = group.join(' ').simplified(); blocks << QVariantMap{{"type", "p"}, {"text", escHtml(t)}}; chars += t.size(); }
            else { const QString t = group.join('\n'); blocks << QVariantMap{{"type", "pre"}, {"text", t}}; chars += t.size(); }
            group.clear();
        };
        for (const QString &l : std::as_const(info)) { if (l.trimmed().isEmpty()) out(); else group << l; }
        out();
        info.clear();
    };
    const QString text = QString::fromUtf8(body);
    for (QString line : text.split('\n')) {
        if (line.endsWith('\r')) line.chop(1);
        if (line == ".") break;
        if (line.isEmpty()) { info << QString(); continue; }
        const QChar ty = line[0];
        const QStringList f = line.mid(1).split('\t');
        const QString name = f.value(0), sel = f.value(1), host = f.value(2).isEmpty() ? base.host() : f.value(2);
        const int port = f.value(3).trimmed().toInt();
        if (ty == 'i') { info << name; continue; }
        if (ty == '3') { info << name; continue; }      // error line: shown as text
        flush();
        QString url, note;
        if (ty == 'h' && sel.startsWith("URL:")) url = sel.mid(4);
        else if (ty == '1' || ty == '0' || ty == '7' || ty == 'h') url = gopherUrl(host, port, ty, sel);
        else if (ty == '8' || ty == 'T') note = "(telnet, not supported)";
        else note = "(file, can't be opened here)";
        if (url.isEmpty()) { blocks << QVariantMap{{"type", "p"}, {"text", escHtml(name) + "  <i>" + escHtml(note) + "</i>"}}; chars += name.size(); continue; }
        links << url;
        const QString tail = ty == '1' ? QStringLiteral(" ›") : ty == '7' ? QStringLiteral("  <i>(search)</i>") : ty == 'h' && sel.startsWith("URL:") ? "  <i>(" + escHtml(QUrl(url).host()) + ")</i>" : QString();
        blocks << QVariantMap{{"type", "li"}, {"text", "<a href=\"L" + QString::number(links.size() - 1) + "\">" + escHtml(name.trimmed().isEmpty() ? url : name) + "</a>" + tail}};
        chars += name.size();
    }
    flush();
    return {{"title", base.host()}, {"blocks", blocks}, {"links", links}, {"images", QVariantList()}, {"forms", QVariantList()}, {"chars", chars}};
}

QVariantMap gemtextDoc(const QString &textIn, const QUrl &base) {
    QVariantList blocks; QStringList links, pre; QString title; bool inPre = false; int chars = 0;
    QString text = textIn; text.replace("\r\n", "\n");
    for (const QString &line : text.split('\n')) {
        if (line.startsWith("```")) {
            if (inPre && !pre.isEmpty()) { const QString t = pre.join('\n'); blocks << QVariantMap{{"type", "pre"}, {"text", t}}; chars += t.size(); }
            pre.clear();
            inPre = !inPre; continue;
        }
        if (inPre) { pre << line; continue; }
        if (line.trimmed().isEmpty()) continue;
        if (line.startsWith("=>")) {
            const QString rest = line.mid(2).trimmed();
            const int sp = rest.indexOf(QRegularExpression("\\s"));
            const QString target = sp < 0 ? rest : rest.left(sp), label = sp < 0 ? QString() : rest.mid(sp).trimmed();
            const QUrl u = base.resolved(QUrl(target, QUrl::TolerantMode));
            links << u.toString(QUrl::FullyEncoded);
            const bool other = u.scheme() != "gemini";
            blocks << QVariantMap{{"type", "li"}, {"text", "<a href=\"L" + QString::number(links.size() - 1) + "\">" + escHtml(label.isEmpty() ? target : label) + "</a>"
                                                     + (other ? "  <i>(" + escHtml(u.scheme() == "http" || u.scheme() == "https" ? u.host() : u.scheme()) + ")</i>" : QString())}};
            chars += label.size() + 1;
            continue;
        }
        QString type = "p", t = line;
        if (line.startsWith("###")) { type = "h3"; t = line.mid(3); }
        else if (line.startsWith("##")) { type = "h2"; t = line.mid(2); }
        else if (line.startsWith("#")) { type = "h1"; t = line.mid(1); }
        else if (line.startsWith("* ")) { type = "li"; t = line.mid(2); }
        else if (line.startsWith(">")) { type = "quote"; t = line.mid(1); }
        t = t.trimmed();
        if (type == "h1" && title.isEmpty()) title = noEmoji(t).trimmed();
        blocks << QVariantMap{{"type", type}, {"text", escHtml(t)}};
        chars += t.size();
    }
    if (inPre && !pre.isEmpty()) { const QString t = pre.join('\n'); blocks << QVariantMap{{"type", "pre"}, {"text", t}}; chars += t.size(); }
    return {{"title", title.isEmpty() ? base.host() : title}, {"blocks", blocks}, {"links", links}, {"images", QVariantList()}, {"forms", QVariantList()}, {"chars", chars}};
}

QVariantMap inputDoc(const QString &prompt, const QUrl &target, bool secret) {
    // a GET form: the Browser sends <target>?__query=<text>, which the small-web loader turns into the real request
    const QVariantMap field{{"name", "__query"}, {"kind", secret ? "password" : "search"}, {"value", ""}, {"checked", false}, {"options", QVariantList()}};
    const QVariantMap submit{{"name", ""}, {"kind", "submit"}, {"value", "Send"}, {"checked", false}, {"options", QVariantList()}};
    const QVariantMap form{{"action", target.toString(QUrl::RemoveQuery | QUrl::FullyEncoded)}, {"method", "get"}, {"fields", QVariantList{field, submit}}};
    QVariantList blocks{
        QVariantMap{{"type", "h2"}, {"text", escHtml(prompt.isEmpty() ? QStringLiteral("Search") : prompt)}},
        QVariantMap{{"type", "field"}, {"form", 0}, {"fi", 0}, {"kind", secret ? "password" : "search"}, {"name", "__query"}, {"label", QString()}, {"hint", secret ? "Hidden input" : "Type here"}, {"value", ""}, {"options", QVariantList()}},
        QVariantMap{{"type", "field"}, {"form", 0}, {"fi", 1}, {"kind", "submit"}, {"name", ""}, {"label", QString()}, {"hint", QString()}, {"value", "Send"}, {"options", QVariantList()}}};
    return {{"title", target.host()}, {"blocks", blocks}, {"links", QStringList()}, {"images", QVariantList()}, {"forms", QVariantList{form}}, {"chars", int(prompt.size())}};
}

// ── search results ──────────────────────────────────────────────────────────
static QString stripTags(const QString &s) { return decodeEntities(stripMarkup(s)).simplified(); }
static QString hostOf(const QString &url) { static const QRegularExpression re("^www\\."); return QUrl(url).host().remove(re); }

QVariantMap ddgResults(const QString &html) {
    const auto CI = QRegularExpression::CaseInsensitiveOption | QRegularExpression::DotMatchesEverythingOption;
    QRegularExpression linkRe("<a\\b([^>]*\\bclass=\"[^\"]*\\bresult__a\\b[^\"]*\"[^>]*)>(.*?)</a>", CI);
    QRegularExpression snipRe("<a\\b[^>]*\\bclass=\"[^\"]*\\bresult__snippet\\b[^\"]*\"[^>]*>(.*?)</a>", CI);
    QList<QRegularExpressionMatch> ms;
    for (auto it = linkRe.globalMatch(html); it.hasNext();) ms << it.next();
    QVariantList blocks;
    for (int i = 0; i < ms.size(); i++) {
        const auto &m = ms[i];
        const int end = i + 1 < ms.size() ? ms[i + 1].capturedStart() : html.size();
        const QString before = html.mid(qMax(0, m.capturedStart() - 400), qMin(400, int(m.capturedStart())));
        if (before.contains("result--ad")) continue;
        QString href = decodeEntities(QRegularExpression("\\bhref=\"([^\"]*)\"").match(m.captured(1)).captured(1));
        if (href.startsWith("//")) href = "https:" + href;
        if (href.contains("duckduckgo.com/y.js")) continue;
        if (href.contains("duckduckgo.com/l/")) {
            const QString u = QUrlQuery(QUrl(href).query()).queryItemValue("uddg", QUrl::FullyDecoded);
            if (u.isEmpty()) continue;
            href = u;
        }
        QString snip;
        const QRegularExpressionMatch sm = snipRe.match(html.mid(m.capturedEnd(), end - m.capturedEnd()));
        if (sm.hasMatch()) snip = stripTags(sm.captured(1));
        const QString title = stripTags(m.captured(2));
        if (title.isEmpty() || href.isEmpty()) continue;
        blocks << QVariantMap{{"type", "res"}, {"text", title}, {"href", href}, {"host", hostOf(href)}, {"sub", snip}};
    }
    QVariantMap doc;
    if (blocks.isEmpty()) {
        QString msg = "No results. Try other words.";
        if (html.contains("anomaly") || html.contains("unusual traffic") || html.contains("captcha", Qt::CaseInsensitive))
            msg = "DuckDuckGo wants a captcha, so it won't show results right now. Wait a few minutes, or switch the search engine in Browser settings.";
        doc = noteDoc(msg);
    } else doc = {{"title", "Search"}, {"blocks", blocks}, {"links", QStringList()}, {"images", QVariantList()}, {"forms", QVariantList()}, {"chars", int(blocks.size()) * 100}};
    doc.insert("search", true);
    return doc;
}

QVariantMap wikiResults(const QByteArray &json, const QString &host) {
    const QJsonArray a = QJsonDocument::fromJson(json).object().value("query").toObject().value("search").toArray();
    QVariantList blocks;
    for (const QJsonValue &v : a) {
        const QJsonObject o = v.toObject();
        const QString title = o.value("title").toString();
        if (title.isEmpty()) continue;
        QString path = title; path.replace(' ', '_');
        const QString url = "https://" + host + "/wiki/" + QString::fromLatin1(QUrl::toPercentEncoding(path, "/:()_,'!*~-."));
        blocks << QVariantMap{{"type", "res"}, {"text", title}, {"href", url}, {"host", host}, {"sub", stripTags(o.value("snippet").toString())}};
    }
    QVariantMap doc = blocks.isEmpty() ? noteDoc("No results. Try other words.")
        : QVariantMap{{"title", "Search"}, {"blocks", blocks}, {"links", QStringList()}, {"images", QVariantList()}, {"forms", QVariantList()}, {"chars", int(blocks.size()) * 100}};
    doc.insert("search", true);
    return doc;
}

}   // namespace BrowserParse

// ── command line test: rmshell --browser-parse file.html [--full] [--search] [--base URL] ─────────
int runBrowserParse(int argc, char **argv) {
    QCoreApplication app(argc, argv);
    bool full = false, search = false, gopher = false, gemini = false;
    QString base = "https://example.org/page";
    QString path;
    for (int i = 2; i < argc; i++) {
        const QByteArray a = argv[i];
        if (a == "--full") full = true;
        else if (a == "--search") search = true;
        else if (a == "--gopher") gopher = true;
        else if (a == "--gemini") gemini = true;
        else if (a == "--base" && i + 1 < argc) base = QString::fromLocal8Bit(argv[++i]);
        else path = QString::fromLocal8Bit(argv[i]);
    }
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) { fprintf(stderr, "browser-parse: can't read %s\n", qPrintable(path)); return 1; }
    const QByteArray raw = f.readAll();
    const QString html = BrowserParse::decodeBody(raw, QString(), !gopher && !gemini);
    const QVariantMap doc = gopher ? BrowserParse::gopherMenu(raw, QUrl(base)) : gemini ? BrowserParse::gemtextDoc(QString::fromUtf8(raw), QUrl(base))
                          : search ? BrowserParse::ddgResults(html) : BrowserParse::htmlToDoc(html, QUrl(base), !full);
    printf("title: %s\n", qPrintable(doc.value("title").toString()));
    printf("chars: %d  links: %d  images: %d  forms: %d\n", doc.value("chars").toInt(), int(doc.value("links").toStringList().size()),
           int(doc.value("images").toList().size()), int(doc.value("forms").toList().size()));
    for (const QVariant &v : doc.value("blocks").toList())
        printf("%s\n", QJsonDocument(QJsonObject::fromVariantMap(v.toMap())).toJson(QJsonDocument::Compact).constData());
    const QStringList links = doc.value("links").toStringList();
    for (int i = 0; i < links.size(); i++) printf("L%d %s\n", i, qPrintable(links[i]));
    int fi = 0;
    for (const QVariant &v : doc.value("forms").toList()) {
        const QVariantMap fm = v.toMap();
        printf("FORM %d %s %s\n", fi++, qPrintable(fm.value("method").toString()), qPrintable(fm.value("action").toString()));
    }
    return 0;
}
