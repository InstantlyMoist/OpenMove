#pragma once
// Text extraction for uploaded books (QtCore and zlib only, so it can be tested alone: tests/booktext.sh).
#include <QByteArray>
#include <QString>
QString webEpubText(const QByteArray &zip, QString *title, QString *author);
QString webPdfText(const QByteArray &pdf);
QString webReflow(const QString &text);
QString webTxtText(const QString &raw);
