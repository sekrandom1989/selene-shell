import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    property string temp: "--"
    property string tempF: "--"
    property string description: ""
    property int code: 0
    property string area: ""
    property real feelsLike: 0
    property int humidity: 0
    property real wind: 0
    property string sunrise: "--:--"
    property string sunset: "--:--"
    property var forecast: []
    property bool ready: false

    property real lat: 0
    property real lon: 0
    property bool located: false
    property string place: Quickshell.env("SELENE_WEATHER_LOCATION") || ""

    readonly property string glyph: root.iconFor(root.code)
    readonly property string dateLabel: {
        const d = new Date();
        const days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
        const months = ["January", "February", "March", "April", "May", "June",
            "July", "August", "September", "October", "November", "December"];
        return days[d.getDay()] + " · " + d.getDate() + " " + months[d.getMonth()];
    }

    function iconFor(c: int): string {
        if (c === 0 || c === 1)
            return String.fromCodePoint(0xF0599);
        if (c === 2)
            return String.fromCodePoint(0xF0595);
        if (c === 3)
            return String.fromCodePoint(0xF0590);
        if (c === 45 || c === 48)
            return String.fromCodePoint(0xF059D);
        if (c >= 51 && c <= 57)
            return String.fromCodePoint(0xF0597);
        if ((c >= 61 && c <= 67) || (c >= 80 && c <= 82))
            return String.fromCodePoint(0xF0592);
        if ((c >= 71 && c <= 77) || c === 85 || c === 86)
            return String.fromCodePoint(0xF059E);
        if (c >= 95)
            return String.fromCodePoint(0xF0593);
        return String.fromCodePoint(0xF0590);
    }

    function describe(c: int): string {
        const map = {
            0: "Clear sky", 1: "Mainly clear", 2: "Partly cloudy", 3: "Overcast",
            45: "Fog", 48: "Rime fog",
            51: "Light drizzle", 53: "Drizzle", 55: "Dense drizzle",
            56: "Freezing drizzle", 57: "Freezing drizzle",
            61: "Light rain", 63: "Rain", 65: "Heavy rain",
            66: "Freezing rain", 67: "Freezing rain",
            71: "Light snow", 73: "Snow", 75: "Heavy snow", 77: "Snow grains",
            80: "Light showers", 81: "Showers", 82: "Violent showers",
            85: "Snow showers", 86: "Heavy snow showers",
            95: "Thunderstorm", 96: "Thunderstorm with hail", 99: "Thunderstorm with hail"
        };
        return map[c] !== undefined ? map[c] : "Unknown";
    }

    function fcDay(iso) {
        const parts = (iso || "").split("-");
        if (parts.length !== 3)
            return "";
        const d = new Date(parseInt(parts[0], 10), parseInt(parts[1], 10) - 1, parseInt(parts[2], 10));
        const days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
        return days[d.getDay()];
    }

    function fcDate(iso) {
        const parts = (iso || "").split("-");
        if (parts.length !== 3)
            return "";
        const d = new Date(parseInt(parts[0], 10), parseInt(parts[1], 10) - 1, parseInt(parts[2], 10));
        const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
            "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
        return months[d.getMonth()] + " " + d.getDate();
    }

    function hhmm(iso) {
        if (!iso || iso.length < 16)
            return "--:--";
        return iso.slice(11, 16);
    }

    function locate() {
        const p = root.place.trim();
        if (p.length > 0 && /^-?\d+(\.\d+)?\s*,\s*-?\d+(\.\d+)?$/.test(p)) {
            const bits = p.split(",");
            root.lat = parseFloat(bits[0]);
            root.lon = parseFloat(bits[1]);
            root.area = root.lat.toFixed(2) + ", " + root.lon.toFixed(2);
            root.located = true;
            Qt.callLater(root.fetch);
            return;
        }
        if (p.length > 0) {
            geoProc.command = ["curl", "-sf", "--max-time", "10", "--get",
                "https://geocoding-api.open-meteo.com/v1/search",
                "--data-urlencode", "name=" + p,
                "--data-urlencode", "count=1"];
            geoProc.running = true;
            return;
        }
        ipProc.running = true;
    }

    Process {
        id: geoProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    const r = j.results && j.results.length > 0 ? j.results[0] : null;
                    if (r) {
                        root.lat = r.latitude;
                        root.lon = r.longitude;
                        root.area = r.name;
                        root.located = true;
                        Qt.callLater(root.fetch);
                        return;
                    }
                } catch (e) {
                    root.area = "";
                }
            }
        }
        onExited: if (!root.located)
            ipProc.running = true
    }

    Process {
        id: ipProc
        command: ["curl", "-sf", "--max-time", "8", "http://ip-api.com/json?fields=status,lat,lon,city"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    if (j.status === "success") {
                        root.lat = j.lat;
                        root.lon = j.lon;
                        root.area = j.city;
                        root.located = true;
                        Qt.callLater(root.fetch);
                    }
                } catch (e) {
                    root.area = "";
                }
            }
        }
    }

    function fetch() {
        if (!root.located || proc.running)
            return;
        proc.command = ["curl", "-sf", "--max-time", "12", "--get",
            "https://api.open-meteo.com/v1/forecast",
            "--data-urlencode", "latitude=" + root.lat,
            "--data-urlencode", "longitude=" + root.lon,
            "--data-urlencode", "current=temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m",
            "--data-urlencode", "daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset",
            "--data-urlencode", "timezone=auto",
            "--data-urlencode", "forecast_days=7"];
        proc.running = true;
    }

    Process {
        id: proc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    const cur = j.current;
                    if (!cur)
                        return;
                    root.temp = Math.round(cur.temperature_2m) + "°";
                    root.tempF = Math.round(cur.temperature_2m * 9 / 5 + 32) + "°";
                    root.code = cur.weather_code;
                    root.description = root.describe(cur.weather_code);
                    root.feelsLike = cur.apparent_temperature;
                    root.humidity = cur.relative_humidity_2m;
                    root.wind = cur.wind_speed_10m;
                    const d = j.daily;
                    if (d && d.time) {
                        root.sunrise = root.hhmm((d.sunrise || [])[0]);
                        root.sunset = root.hhmm((d.sunset || [])[0]);
                        const out = [];
                        for (let i = 0; i < d.time.length; i++) {
                            out.push({
                                date: d.time[i],
                                day: i === 0 ? "Today" : root.fcDay(d.time[i]),
                                label: root.fcDate(d.time[i]),
                                code: (d.weather_code || [])[i] || 0,
                                max: Math.round((d.temperature_2m_max || [])[i]),
                                min: Math.round((d.temperature_2m_min || [])[i])
                            });
                        }
                        root.forecast = out;
                    }
                    root.ready = true;
                } catch (e) {
                    console.log("weather parse error", e);
                }
            }
        }
    }

    Timer {
        interval: 1800000
        running: true
        repeat: true
        onTriggered: root.located ? root.fetch() : root.locate()
    }

    Component.onCompleted: root.locate()
}
