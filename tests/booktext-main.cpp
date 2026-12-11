// Test harness for booktext.cpp (see tests/booktext.sh): booktext txt|epub FILE prints the extracted text.
#include "booktext.h"
#include <QFile>
#include <cstdio>
int main(int argc, char **argv) {
    if (argc < 3) return 2;
    QFile f(QString::fromLocal8Bit(argv[2]));
    if (!f.open(QIODevice::ReadOnly)) return 3;
    const QByteArray b = f.readAll();
    QString title, author, t;
    if (qstrcmp(argv[1], "txt") == 0) t = webTxtText(QString::fromUtf8(b));
    else { t = webEpubText(b, &title, &author); printf("TITLE %s\nAUTHOR %s\n", title.toUtf8().constData(), author.toUtf8().constData()); }
    fputs(t.toUtf8().constData(), stdout); fputs("\n", stdout);
    return 0;
}
