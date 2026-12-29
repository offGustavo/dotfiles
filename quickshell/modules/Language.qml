import QtQuick
import qs
import qs.components
import qs.services

Module {
    // waybar's {short}: xkb short name ("us", "br") guessed from the
    // layout's long name.
    function short(name) {
        const countries = {
            "Brazil": "br", "Portugal": "pt", "US": "us", "UK": "gb",
            "Germany": "de", "France": "fr", "Spain": "es", "Italy": "it"
        };
        const m = name.match(/\(([^,)]+)/);
        if (m) {
            const c = m[1].trim().split(/\s+/)[0].replace(/[.,]$/, "");
            if (countries[c]) return countries[c];
        }
        return name.slice(0, 2).toLowerCase();
    }

    visible: Compositor.currentLayout !== ""
    text: " " + short(Compositor.currentLayout)
    tooltip: Compositor.currentLayout
    onClicked: Compositor.switchLayoutNext()
}
