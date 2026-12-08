// Browser app: turns HTML, search result pages and plain text into a simple block list for QML.
// Pure parsing (QtCore only), so it can be tested offline: `rmshell --browser-parse file.html`.
#pragma once
#include <QByteArray>
#include <QString>
#include <QUrl>
#include <QVariantMap>

namespace BrowserParse {
// {title, blocks:[{type: h1|h2|h3|p|li|quote|pre|tr|img|hr|res|field|note, text, ...}], links:[url], images:[{block, src}],
//  forms:[{action, method, fields:[{name, kind, value, checked, options}]}], chars}
//   text is Qt StyledText (escaped, with <b> <i> <u> <br> and <a href="L<n>"> pointing into links) except for pre/res/note, which are plain.
//   field blocks: {type:"field", form, fi, kind: text|password|email|number|tel|url|search|checkbox|radio|select|submit, name, label, hint, value, options:[{v,t}]}
QVariantMap htmlToDoc(const QString &html, const QUrl &base, bool reader);
QVariantMap ddgResults(const QString &html);                           // DuckDuckGo HTML endpoint
QVariantMap wikiResults(const QByteArray &json, const QString &host);  // MediaWiki list=search
QVariantMap textDoc(const QString &text, const QString &title = QString());
QVariantMap noteDoc(const QString &message);
// The small web. gopherMenu: a Gopher menu (type 1/7 reply); links point to gopher:// (or http for "URL:" items).
// gemtextDoc: a text/gemini page; links are resolved against base. Both fill the same doc shape as htmlToDoc.
QVariantMap gopherMenu(const QByteArray &body, const QUrl &base);
QVariantMap gemtextDoc(const QString &text, const QUrl &base);
QVariantMap inputDoc(const QString &prompt, const QUrl &target, bool secret);   // a one-field form (Gopher search, Gemini input)
QString gopherUrl(const QString &host, int port, QChar type, const QString &selector);
QString decodeEntities(const QString &s);
QString decodeBody(const QByteArray &body, const QString &contentType, bool sniffMeta);   // charset from header, BOM or <meta>
}
int runBrowserParse(int argc, char **argv);   // rmshell --browser-parse file.html [--full] [--search | --gopher | --gemini] [--base URL]
