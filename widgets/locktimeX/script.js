/* locktimeX - clock logic
   Self-contained: updates every second, no network, no external deps.
   If the host engine (LegacyHTML) exposes a battery level, we show it. */

(function () {
  "use strict";

  var hh = document.getElementById("hh");
  var mm = document.getElementById("mm");
  var ampm = document.getElementById("ampm");
  var weekday = document.getElementById("weekday");
  var monthday = document.getElementById("monthday");
  var battery = document.getElementById("battery");
  var greeting = document.getElementById("greeting");

  var DAYS = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
  var MONTHS = ["January", "February", "March", "April", "May", "June",
                "July", "August", "September", "October", "November", "December"];

  function pad(n) { return (n < 10 ? "0" : "") + n; }

  function greet(h) {
    if (h < 5)  return "Good night";
    if (h < 12) return "Good morning";
    if (h < 17) return "Good afternoon";
    if (h < 21) return "Good evening";
    return "Good night";
  }

  function tick() {
    var d = new Date();
    var h = d.getHours();
    var m = d.getMinutes();

    // 12-hour display with AM/PM
    var h12 = h % 12;
    if (h12 === 0) h12 = 12;
    hh.textContent = pad(h12);
    mm.textContent = pad(m);
    ampm.textContent = (h < 12) ? "AM" : "PM";

    weekday.textContent = DAYS[d.getDay()];
    monthday.textContent = MONTHS[d.getMonth()] + " " + d.getDate();
    greeting.textContent = greet(h);

    // battery, if the engine provides it (window.__battery is 0..1)
    if (typeof window.__battery === "number" && !isNaN(window.__battery)) {
      battery.textContent = Math.round(window.__battery * 100) + "%";
    }
  }

  tick();
  setInterval(tick, 1000);

  // Let the engine know we are alive (used by some widget APIs)
  if (window.webkit && window.webkit.messageHandlers) {
    // no-op: placeholder for native bridges
  }
})();
