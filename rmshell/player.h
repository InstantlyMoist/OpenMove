#pragma once
// Music and internet radio over Bluetooth headphones. mpg123 runs in remote-control mode inside the audio
// add-on's chroot (audio-run.sh remote) and plays to bluealsa; this object drives it over stdin/stdout.
// Songs: the MP3s in <home>/music (seen as /music in the chroot). Radio: http(s) MP3 streams.
#include <QObject>
#include <QProcess>
#include <QVariantList>
#include <QTimer>
#include <QNetworkAccessManager>

class Bt;

class Player : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool available READ available NOTIFY availableChanged)
    Q_PROPERTY(bool headphones READ headphones NOTIFY headphonesChanged)
    Q_PROPERTY(QString state READ state NOTIFY stateChanged)          // stopped, loading, playing, paused, error
    Q_PROPERTY(QString error READ error NOTIFY stateChanged)
    Q_PROPERTY(QString source READ source NOTIFY trackChanged)        // music, radio, ""
    Q_PROPERTY(QString title READ title NOTIFY trackChanged)
    Q_PROPERTY(QString artist READ artist NOTIFY trackChanged)
    Q_PROPERTY(int position READ position NOTIFY positionChanged)
    Q_PROPERTY(int duration READ duration NOTIFY positionChanged)
    Q_PROPERTY(int volume READ volume NOTIFY volumeChanged)
    Q_PROPERTY(QVariantList tracks READ tracks NOTIFY tracksChanged)
    Q_PROPERTY(int index READ index NOTIFY trackChanged)
    Q_PROPERTY(bool shuffle READ shuffle WRITE setShuffle NOTIFY modeChanged)
    Q_PROPERTY(bool repeat READ repeat WRITE setRepeat NOTIFY modeChanged)
    Q_PROPERTY(QVariant downloading READ downloading NOTIFY downloadingChanged)
    Q_PROPERTY(QString musicFolder READ musicFolder CONSTANT)
public:
    Player(const QString &home, Bt *bt, QObject *parent = nullptr);
    ~Player() override;
    bool available() const;
    bool headphones() const { return m_headphones; }
    QString state() const { return m_state; }
    QString error() const { return m_error; }
    QString source() const { return m_source; }
    QString title() const { return m_title; }
    QString artist() const { return m_artist; }
    int position() const { return m_pos; }
    int duration() const { return m_dur; }
    int volume() const { return m_volume; }
    QVariantList tracks() const { return m_tracks; }
    int index() const { return m_index; }
    bool shuffle() const { return m_shuffle; }
    bool repeat() const { return m_repeat; }
    void setShuffle(bool s) { m_shuffle = s; emit modeChanged(); }
    void setRepeat(bool r) { m_repeat = r; emit modeChanged(); }
    QVariant downloading() const { return m_dlTotal ? QVariant(QVariantMap{{"done", m_dlDone}, {"total", m_dlTotal}, {"name", m_dlName}}) : QVariant(); }
    QString musicFolder() const { return m_music; }

    Q_INVOKABLE void playTrack(int i);
    Q_INVOKABLE void playUrl(const QString &url, const QString &station);
    Q_INVOKABLE void toggle();
    Q_INVOKABLE void stop();
    Q_INVOKABLE void next();
    Q_INVOKABLE void prev();
    Q_INVOKABLE void seek(int deltaSeconds);
    Q_INVOKABLE void setVolume(int v);
    Q_INVOKABLE void rescan();
    Q_INVOKABLE void downloadSamples(const QVariantList &list);   // [{url, file, title, artist, licence}]

signals:
    void availableChanged();
    void headphonesChanged();
    void stateChanged();
    void trackChanged();
    void positionChanged();
    void volumeChanged();
    void tracksChanged();
    void modeChanged();
    void downloadingChanged();

private:
    bool ensure();                 // mpg123 running
    void send(const QString &cmd);
    void onLine(const QString &line);
    void setState(const QString &s, const QString &err = QString());
    void downloadNext();
    QString m_home, m_music;
    Bt *m_bt;
    QProcess *m_proc = nullptr;
    QByteArray m_buf;
    QString m_state = "stopped", m_error, m_source, m_title, m_artist, m_lastUrl;
    int m_pos = 0, m_dur = 0, m_volume = 70, m_index = -1;
    bool m_shuffle = false, m_repeat = false, m_headphones = false;
    bool m_userStop = false, m_sawPlay = false;
    qint64 m_lastPosEmit = 0;
    QVariantList m_tracks;
    QNetworkAccessManager m_net;
    QVariantList m_dlQueue;
    int m_dlDone = 0, m_dlTotal = 0;
    QString m_dlName;
};
