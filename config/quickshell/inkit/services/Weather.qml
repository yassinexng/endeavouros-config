pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import QtPositioning

import qs.modules.common

Singleton {
    id: root
    // 10 minute
    readonly property int fetchInterval: Config.options.bar.weather.fetchInterval * 60 * 1000
    readonly property string city: Config.options.bar.weather.city
    readonly property bool useUSCS: Config.options.bar.weather.useUSCS
    property bool gpsActive: Config.options.bar.weather.enableGPS

    onUseUSCSChanged: {
        root.getData();
    }
    onCityChanged: {
        root.getData();
    }

    property var location: ({
        valid: false,
        lat: 0,
        lon: 0
    })

    property var data: ({
        uv: 0,
        humidity: 0,
        sunrise: 0,
        sunset: 0,
        windDir: 0,
        wCode: 0,
        city: 0,
        wind: 0,
        precip: 0,
        visib: 0,
        press: 0,
        temp: 0,
        tempFeelsLike: 0,
        lastRefresh: 0,
    })

    property var lastPayload: null
    property bool usingCache: false
    readonly property string cachePath: Quickshell.env("HOME") + "/.cache/quickshell/weather.json"

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function formatCacheTime(savedAt) {
        const date = new Date(savedAt);
        if (isNaN(date.getTime())) return Translation.tr("Cached weather");
        return Translation.tr("Cached %1").arg(date.toLocaleTimeString(Qt.locale(), Locale.ShortFormat));
    }

    function saveCache(payload) {
        root.lastPayload = payload;
        const body = JSON.stringify({ savedAt: Date.now(), payload: payload });
        Quickshell.execDetached([
            "bash", "-c",
            `mkdir -p ${root.shellQuote(Quickshell.env("HOME") + "/.cache/quickshell")} && printf '%s' ${root.shellQuote(body)} > ${root.shellQuote(root.cachePath + ".tmp")} && mv ${root.shellQuote(root.cachePath + ".tmp")} ${root.shellQuote(root.cachePath)}`
        ]);
    }

    function loadCache() {
        cacheReadProc.running = false;
        cacheReadProc.running = true;
    }

    function refineData(data, cachedAt) {
        let temp = {};
        temp.uv = data?.current?.uvIndex || 0;
        temp.humidity = (data?.current?.humidity || 0) + "%";
        temp.sunrise = data?.astronomy?.sunrise || "0.0";
        temp.sunset = data?.astronomy?.sunset || "0.0";
        temp.windDir = data?.current?.winddir16Point || "N";
        temp.wCode = data?.current?.weatherCode || "113";
        temp.city = data?.location?.areaName[0]?.value || "City";
        temp.temp = "";
        temp.tempFeelsLike = "";
        if (root.useUSCS) {
            temp.wind = (data?.current?.windspeedMiles || 0) + " mph";
            temp.precip = (data?.current?.precipInches || 0) + " in";
            temp.visib = (data?.current?.visibilityMiles || 0) + " m";
            temp.press = (data?.current?.pressureInches || 0) + " psi";
            temp.temp += (data?.current?.temp_F || 0);
            temp.tempFeelsLike += (data?.current?.FeelsLikeF || 0);
            temp.temp += "°F";
            temp.tempFeelsLike += "°F";
        } else {
            temp.wind = (data?.current?.windspeedKmph || 0) + " km/h";
            temp.precip = (data?.current?.precipMM || 0) + " mm";
            temp.visib = (data?.current?.visibility || 0) + " km";
            temp.press = (data?.current?.pressure || 0) + " hPa";
            temp.temp += (data?.current?.temp_C || 0);
            temp.tempFeelsLike += (data?.current?.FeelsLikeC || 0);
            temp.temp += "°C";
            temp.tempFeelsLike += "°C";
        }
        temp.lastRefresh = cachedAt ? root.formatCacheTime(cachedAt) : DateTime.time + " • " + DateTime.date;
        root.data = temp;
        if (!cachedAt) {
            root.usingCache = false;
            root.saveCache(data);
        } else {
            root.usingCache = true;
        }
    }

    function getData() {
        if (fetcher.running) return;
        const location = root.gpsActive && root.location.valid ? `${root.location.lat},${root.location.long}` : encodeURIComponent(root.city.trim());
        fetcher.command = ["curl", "-q", "-fsS", "--max-time", "9", "https://wttr.in/" + location + "?format=j1"];
        fetcher.running = true;
    }

    function formatCityName(cityName) {
        return cityName.trim().split(/\s+/).join('+');
    }

    Component.onCompleted: {
        root.loadCache();
        if (!root.gpsActive) return;
        console.info("[WeatherService] Starting the GPS service.");
        positionSource.start();
    }

    Process {
        id: fetcher
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.length === 0) {
                    root.loadCache();
                    return;
                }
                try {
                    const parsedData = JSON.parse(text);
                    if (!parsedData.current_condition?.[0] || !parsedData.nearest_area?.[0]) { root.loadCache(); return }
                    root.refineData({ current: parsedData.current_condition[0], location: parsedData.nearest_area[0], astronomy: parsedData.weather?.[0]?.astronomy?.[0] });
                    // console.info(`[ data: ${JSON.stringify(parsedData)}`);
                } catch (e) {
                    console.error(`[WeatherService] ${e.message}`);
                    root.loadCache();
                }
            }
        }
    }

    Process {
        id: cacheReadProc
        command: ["bash", "-c", `[ -r '${root.cachePath}' ] && cat '${root.cachePath}'`]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.length === 0) return;
                try {
                    const cached = JSON.parse(text);
                    if (cached.payload) root.refineData(cached.payload, cached.savedAt);
                } catch (e) {
                    console.error(`[WeatherService] cache: ${e.message}`);
                }
            }
        }
    }

    PositionSource {
        id: positionSource
        updateInterval: root.fetchInterval

        onPositionChanged: {
            // update the location if the given location is valid
            // if it fails getting the location, use the last valid location
            if (position.latitudeValid && position.longitudeValid) {
                root.location.lat = position.coordinate.latitude;
                root.location.long = position.coordinate.longitude;
                root.location.valid = true;
                // console.info(`📍 Location: ${position.coordinate.latitude}, ${position.coordinate.longitude}`);
                root.getData();
                // if can't get initialized with valid location deactivate the GPS
            } else {
                root.gpsActive = root.location.valid ? true : false;
                console.error("[WeatherService] Failed to get the GPS location.");
            }
        }

        onValidityChanged: {
            if (!positionSource.valid) {
                positionSource.stop();
                root.location.valid = false;
                root.gpsActive = false;
                Quickshell.execDetached(["notify-send", Translation.tr("Weather Service"), Translation.tr("Cannot find a GPS service. Using the fallback method instead."), "-a", "Shell"]);
                console.error("[WeatherService] Could not aquire a valid backend plugin.");
            }
        }
    }

    Timer {
        running: !root.gpsActive || !root.location.valid
        repeat: true
        interval: root.fetchInterval
        triggeredOnStart: true
        onTriggered: root.getData()
    }
}
