import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>What it is.</b> The next 10 upcoming orbital launches worldwide, from the Launch Library 2 database by The Space Devs."),
        "",
        root.t("<b>Countdown.</b> T-3d 04h 12m is the time until liftoff in days, hours and minutes. It updates every minute."),
        "",
        root.t("<b>Status.</b> <b>Go</b> (green) means the launch is confirmed to proceed. <b>TBD</b> (amber) means the date or details are still to be confirmed. Grey means any other status, such as Hold or In Flight."),
        "",
        root.t("<b>Details.</b> Tap a launch for the rocket provider, the launch pad and location, the mission and its description."),
        "",
        root.t("<b>Window passed</b> means the planned time has gone, but the database may not have caught up yet."),
        "",
        root.t("<b>Tips.</b> Times are shown in the tablet's local time. Launch dates often slip, so check the status before you plan to watch. Tap Refresh when online; the free service allows only a limited number of requests per hour.")
    ].join("\n")
}
