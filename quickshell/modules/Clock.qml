import QtQuick
import Quickshell
import qs
import qs.components

Module {
    id: root

    text: Qt.formatDateTime(clock.date, "HH:mm  ddd dd, MMM")
    tooltip: hovered ? calendar(clock.date) : ""
    tooltipFormat: Text.StyledText
    tooltipMono: true

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    function isoWeek(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        const day = t.getUTCDay() || 7;
        t.setUTCDate(t.getUTCDate() + 4 - day);
        const y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
        return Math.ceil(((t - y0) / 86400000 + 1) / 7);
    }

    function pad(s, n) {
        s = String(s);
        while (s.length < n) s = " " + s;
        return s;
    }

    // Month grid like waybar's calendar tooltip (weeks start on Sunday,
    // week numbers on the right, today highlighted).
    function calendar(now) {
        const y = now.getFullYear(), m = now.getMonth();
        const nbsp = s => s.replace(/ /g, "&nbsp;");
        const c = (col, s, extra) => `<font color="${col}">${extra ? "<b>" + s + "</b>" : s}</font>`;
        let out = `<b>${Qt.formatDate(now, "yyyy MMMM")}</b><br><br>`;
        out += c(Theme.fgDark, nbsp(["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"].map(d => pad(d, 2)).join(" ")), true) + "<br>";

        const first = new Date(y, m, 1);
        const days = new Date(y, m + 1, 0).getDate();
        let cells = [];
        for (let i = 0; i < first.getDay(); i++) cells.push(nbsp("  "));
        for (let d = 1; d <= days; d++) {
            const s = nbsp(pad(d, 2));
            cells.push(d === now.getDate() ? `<font color="${Theme.blue}"><b><u>${s}</u></b></font>` : s);
        }
        for (let i = 0; i < cells.length; i += 7) {
            const week = cells.slice(i, i + 7);
            const ref = new Date(y, m, Math.max(1, i - first.getDay() + 1));
            while (week.length < 7) week.push(nbsp("  "));
            out += week.join("&nbsp;") + "&nbsp;&nbsp;" + c(Theme.fgDark, "W" + String(isoWeek(ref)).padStart(2, "0"), true) + "<br>";
        }
        return out.replace(/<br>$/, "");
    }
}
